//! Armory pictures of whole characters. Blizzard's picture has a lot of empty
//! space around the figure, and how much depends on race and weapons. Cutting
//! it off here lets every place that shows a figure give it the same room.
use crate::model::{picture_from_link, FULL_PICTURE};
use std::io::Read;
use std::time::Duration;

/// What the figure's file is called in the app's folder and in the game's.
pub fn file_name(picture: &str) -> Option<String> {
    let picture = picture_from_link(&format!("{picture}{FULL_PICTURE}"))?;
    let parts: Vec<&str> = picture.split_once("/forever-")?.1.split('/').collect();
    let [region, _, server, _, number] = parts[..] else { return None };
    Some(format!("{region}-{server}-{number}"))
}

/// None when the armory has no picture of this character yet.
pub fn download(picture: &str) -> Result<Option<Vec<u8>>, String> {
    const MOST: u64 = 32 << 20;
    let picture = picture_from_link(&format!("{picture}{FULL_PICTURE}")).ok_or("That isn't an armory picture.")?;
    let http = reqwest::blocking::Client::builder().timeout(Duration::from_secs(30)).build().map_err(|e| e.to_string())?;
    let reply = http.get(format!("{picture}{FULL_PICTURE}")).send().map_err(|e| e.to_string())?;
    match reply.status().as_u16() {
        200 => {}
        403 | 404 => return Ok(None),
        other => return Err(format!("The armory answered {other}.")),
    }
    let mut bytes = Vec::new();
    reply.take(MOST).read_to_end(&mut bytes).map_err(|e| e.to_string())?;
    Ok(Some(bytes))
}

#[derive(Debug, Clone, PartialEq)]
pub struct Figure {
    pub width: usize,
    pub height: usize,
    /// Four bytes for each pixel, row by row from the top.
    pub rgba: Vec<u8>,
}

impl Figure {
    pub fn from_png(bytes: &[u8]) -> Result<Figure, String> {
        const LONGEST: u32 = 4096;
        let mut decoder = png::Decoder::new(std::io::Cursor::new(bytes));
        decoder.set_transformations(png::Transformations::normalize_to_color8() | png::Transformations::ALPHA);
        let mut reader = decoder.read_info().map_err(|e| e.to_string())?;
        if reader.info().width > LONGEST || reader.info().height > LONGEST {
            return Err("The picture is too large.".into());
        }
        let mut raw = vec![0; reader.output_buffer_size().ok_or("The picture is too large.")?];
        let info = reader.next_frame(&mut raw).map_err(|e| e.to_string())?;
        raw.truncate(info.buffer_size());
        let rgba = match info.color_type {
            png::ColorType::Rgba => raw,
            png::ColorType::GrayscaleAlpha => raw.chunks_exact(2).flat_map(|p| [p[0], p[0], p[0], p[1]]).collect(),
            _ => return Err("The picture has an unknown format.".into()),
        };
        Ok(Figure { width: info.width as usize, height: info.height as usize, rgba })
    }

    /// Without the empty space around it. None when there is nothing to see.
    pub fn cropped(&self) -> Option<Figure> {
        // Soft shadows and stray pixels don't count.
        const VISIBLE: u8 = 24;
        let seen = |x: usize, y: usize| self.rgba[(y * self.width + x) * 4 + 3] >= VISIBLE;
        let rows: Vec<usize> = (0..self.height).filter(|&y| (0..self.width).any(|x| seen(x, y))).collect();
        let (top, bottom) = (*rows.first()?, *rows.last()?);
        let columns: Vec<usize> = (0..self.width).filter(|&x| (top..=bottom).any(|y| seen(x, y))).collect();
        let (left, right) = (*columns.first()?, *columns.last()?);
        let width = right - left + 1;
        let rgba = (top..=bottom).flat_map(|y| &self.rgba[(y * self.width + left) * 4..][..width * 4]).copied().collect();
        Some(Figure { width, height: bottom - top + 1, rgba })
    }

    /// Scaled to fit the box, standing in the middle of its lower edge.
    pub fn standing_in(&self, width: usize, height: usize, room: usize) -> Figure {
        let scale = (room as f64 / self.width as f64).min(height as f64 / self.height as f64);
        let (w, h) = (((self.width as f64 * scale).round() as usize).clamp(1, room), ((self.height as f64 * scale).round() as usize).clamp(1, height));
        let small = self.scaled(w, h);
        let mut rgba = vec![0; width * height * 4];
        let (left, top) = ((width - w) / 2, height - h);
        for y in 0..h {
            rgba[((top + y) * width + left) * 4..][..w * 4].copy_from_slice(&small.rgba[y * w * 4..][..w * 4]);
        }
        Figure { width, height, rgba }
    }

    /// Every new pixel is the average of what it covers. See-through pixels
    /// count for less, or their hidden color would show around the edges.
    pub fn scaled(&self, width: usize, height: usize) -> Figure {
        let span = |i: usize, new: usize, old: usize| {
            let start = i * old / new;
            (start, ((i + 1) * old).div_ceil(new).clamp(start + 1, old))
        };
        let mut rgba = Vec::with_capacity(width * height * 4);
        for y in 0..height {
            let (top, bottom) = span(y, height, self.height);
            for x in 0..width {
                let (left, right) = span(x, width, self.width);
                let mut sum = [0u64; 4];
                for row in top..bottom {
                    for p in self.rgba[(row * self.width + left) * 4..][..(right - left) * 4].chunks_exact(4) {
                        let alpha = u64::from(p[3]);
                        (0..3).for_each(|i| sum[i] += u64::from(p[i]) * alpha);
                        sum[3] += alpha;
                    }
                }
                let count = ((bottom - top) * (right - left)) as u64;
                rgba.extend((0..3).map(|i| if sum[3] == 0 { 0 } else { (sum[i] / sum[3]) as u8 }));
                rgba.push((sum[3] / count) as u8);
            }
        }
        Figure { width, height, rgba }
    }

    pub fn png(&self) -> Result<Vec<u8>, String> {
        let mut out = Vec::new();
        let mut encoder = png::Encoder::new(&mut out, self.width as u32, self.height as u32);
        encoder.set_color(png::ColorType::Rgba);
        encoder.set_depth(png::BitDepth::Eight);
        let mut writer = encoder.write_header().map_err(|e| e.to_string())?;
        writer.write_image_data(&self.rgba).map_err(|e| e.to_string())?;
        writer.finish().map_err(|e| e.to_string())?;
        Ok(out)
    }

    /// The format the game reads. It wants sides like 256 or 512.
    pub fn tga(&self) -> Vec<u8> {
        let mut out = vec![0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        out.extend((self.width as u16).to_le_bytes());
        out.extend((self.height as u16).to_le_bytes());
        // 32 bits, 8 of them alpha, rows from the bottom up like the addon's own art.
        out.extend([32, 8]);
        for row in self.rgba.chunks_exact(self.width * 4).rev() {
            out.extend(row.chunks_exact(4).flat_map(|p| [p[2], p[1], p[0], p[3]]));
        }
        out
    }
}
