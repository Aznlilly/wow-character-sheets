//! Reads the data files WoW writes for addons. They are Lua source, but only
//! ever plain assignments of literals, so this parses that subset and never
//! runs anything.
use std::collections::BTreeMap;

#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]
pub enum Key {
    Int(i64),
    Str(String),
}

#[derive(Debug, Clone, PartialEq)]
pub enum Value {
    Nil,
    Bool(bool),
    Num(f64),
    Str(String),
    Table(BTreeMap<Key, Value>),
}

static NIL: Value = Value::Nil;

impl Value {
    pub fn get(&self, key: &str) -> &Value {
        match self {
            Value::Table(t) => t.get(&Key::Str(key.to_string())).unwrap_or(&NIL),
            _ => &NIL,
        }
    }
    pub fn str(&self) -> Option<String> {
        match self {
            Value::Str(s) => Some(s.clone()),
            _ => None,
        }
    }
    pub fn int(&self) -> Option<i64> {
        match self {
            Value::Num(n) => Some(*n as i64),
            _ => None,
        }
    }
    pub fn truthy(&self) -> bool {
        !matches!(self, Value::Nil | Value::Bool(false))
    }
    /// The entries with whole-number keys, in order.
    pub fn numbered(&self) -> impl Iterator<Item = (i64, &Value)> {
        self.entries().filter_map(|(k, v)| match k {
            Key::Int(i) => Some((*i, v)),
            Key::Str(_) => None,
        })
    }
    pub fn entries(&self) -> impl Iterator<Item = (&Key, &Value)> {
        let table = match self {
            Value::Table(t) => Some(t),
            _ => None,
        };
        table.into_iter().flatten()
    }
}

/// Nil in a table means that nothing is there. The game writes it for the gaps in a
/// list, such as gear slots and bag slots with nothing in them.
fn put(table: &mut BTreeMap<Key, Value>, key: Key, value: Value) {
    if value != Value::Nil {
        table.insert(key, value);
    }
}

/// Parses a whole file into its global variables.
pub fn parse(source: &[u8]) -> Result<BTreeMap<String, Value>, String> {
    let mut p = Parser { src: source, pos: 0 };
    if source.starts_with(&[0xEF, 0xBB, 0xBF]) {
        p.pos = 3;
    }
    let mut globals = BTreeMap::new();
    loop {
        p.skip_space();
        if p.pos >= p.src.len() {
            return Ok(globals);
        }
        let name = p.identifier()?;
        p.expect(b'=')?;
        let value = p.value(0)?;
        globals.insert(name, value);
    }
}

struct Parser<'a> {
    src: &'a [u8],
    pos: usize,
}

impl Parser<'_> {
    fn error<T>(&self, message: &str) -> Result<T, String> {
        let end = self.pos.min(self.src.len());
        let line = self.src[..end].iter().filter(|b| **b == b'\n').count() + 1;
        Err(format!("line {line}: {message}"))
    }

    fn peek(&self) -> Option<u8> {
        self.src.get(self.pos).copied()
    }

    fn skip_space(&mut self) {
        while let Some(c) = self.peek() {
            if c.is_ascii_whitespace() || c == b';' {
                self.pos += 1;
            } else if self.src[self.pos..].starts_with(b"--") {
                while self.peek().is_some_and(|c| c != b'\n') {
                    self.pos += 1;
                }
            } else {
                break;
            }
        }
    }

    fn expect(&mut self, wanted: u8) -> Result<(), String> {
        self.skip_space();
        if self.peek() == Some(wanted) {
            self.pos += 1;
            return Ok(());
        }
        self.error(&format!("expected '{}'", wanted as char))
    }

    fn identifier(&mut self) -> Result<String, String> {
        self.skip_space();
        let start = self.pos;
        while self.peek().is_some_and(|c| c.is_ascii_alphanumeric() || c == b'_') {
            self.pos += 1;
        }
        if start == self.pos {
            return self.error("expected a name");
        }
        Ok(String::from_utf8_lossy(&self.src[start..self.pos]).into_owned())
    }

    fn value(&mut self, depth: usize) -> Result<Value, String> {
        if depth > 100 {
            return self.error("nested too deeply");
        }
        self.skip_space();
        match self.peek() {
            Some(b'{') => self.table(depth),
            Some(b'"') => Ok(Value::Str(self.string()?)),
            Some(c) if c.is_ascii_digit() || c == b'-' || c == b'.' => self.number(),
            Some(c) if c.is_ascii_alphabetic() => match self.identifier()?.as_str() {
                "nil" => Ok(Value::Nil),
                "true" => Ok(Value::Bool(true)),
                "false" => Ok(Value::Bool(false)),
                other => self.error(&format!("unexpected '{other}'")),
            },
            _ => self.error("expected a value"),
        }
    }

    fn number(&mut self) -> Result<Value, String> {
        let start = self.pos;
        while self.peek().is_some_and(|c| c.is_ascii_alphanumeric() || matches!(c, b'-' | b'+' | b'.' | b'#')) {
            self.pos += 1;
        }
        let text = String::from_utf8_lossy(&self.src[start..self.pos]);
        // The game writes these for infinity and not-a-number.
        if text.contains('#') {
            return Ok(Value::Nil);
        }
        match text.parse() {
            Ok(n) => Ok(Value::Num(n)),
            Err(_) => self.error("bad number"),
        }
    }

    fn string(&mut self) -> Result<String, String> {
        self.pos += 1;
        let mut out = Vec::new();
        loop {
            let Some(c) = self.peek() else {
                return self.error("text is cut off");
            };
            self.pos += 1;
            match c {
                b'"' => return Ok(String::from_utf8_lossy(&out).into_owned()),
                b'\\' => {
                    let Some(e) = self.peek() else {
                        return self.error("text is cut off");
                    };
                    self.pos += 1;
                    match e {
                        b'n' => out.push(b'\n'),
                        b'r' => out.push(b'\r'),
                        b't' => out.push(b'\t'),
                        b'0'..=b'9' => {
                            let mut code = (e - b'0') as u32;
                            for _ in 0..2 {
                                match self.peek() {
                                    Some(d) if d.is_ascii_digit() => {
                                        code = code * 10 + (d - b'0') as u32;
                                        self.pos += 1;
                                    }
                                    _ => break,
                                }
                            }
                            out.push(code as u8);
                        }
                        other => out.push(other),
                    }
                }
                other => out.push(other),
            }
        }
    }

    fn table(&mut self, depth: usize) -> Result<Value, String> {
        self.pos += 1;
        let mut table = BTreeMap::new();
        let mut next = 1;
        loop {
            self.skip_space();
            match self.peek() {
                None => return self.error("the file is cut off"),
                Some(b'}') => {
                    self.pos += 1;
                    return Ok(Value::Table(table));
                }
                Some(b',') => self.pos += 1,
                Some(b'[') => {
                    self.pos += 1;
                    let key = match self.value(depth + 1)? {
                        Value::Str(s) => Key::Str(s),
                        Value::Num(n) => Key::Int(n as i64),
                        _ => return self.error("unsupported key"),
                    };
                    self.expect(b']')?;
                    self.expect(b'=')?;
                    let value = self.value(depth + 1)?;
                    put(&mut table, key, value);
                }
                Some(_) => {
                    let value = self.value(depth + 1)?;
                    put(&mut table, Key::Int(next), value);
                    next += 1;
                }
            }
        }
    }
}
