pub type Entity = u64;

#[derive(Clone, Debug, PartialEq)]
pub enum Value {
    Str(String),
    Int(i64),
    Bool(bool),
}

#[derive(Clone, Debug)]
pub struct Datom {
    pub e: Entity,
    pub a: String,
    pub v: Value,
}

#[derive(Clone, Debug, Default)]
pub struct Db(pub Vec<Datom>);

impl Db {
    pub fn transact(&self, facts: impl IntoIterator<Item = Datom>) -> Db {
        Db(self.0.iter().cloned().chain(facts).collect())
    }

    pub fn get(&self, e: Entity, a: &str) -> Option<&Value> {
        self.history(e, a).next()
    }

    pub fn history(&self, e: Entity, a: &str) -> impl Iterator<Item = &Value> {
        self.0.iter().rev().filter(move |d| d.e == e && d.a == a).map(|d| &d.v)
    }
}

pub fn encode(db: &Db) -> String {
    db.0.iter().map(|d| {
        let v = match &d.v { Value::Str(s) => format!("s{}", escape(s)), Value::Int(i) => format!("i{i}"), Value::Bool(b) => format!("b{b}") };
        format!("{}\t{}\t{v}\n", d.e, escape(&d.a))
    }).collect()
}

pub fn decode(s: &str) -> Db {
    Db(s.lines().filter_map(|line| {
        let mut fields = line.splitn(3, '\t');
        let e = fields.next()?.parse().ok()?;
        let a = unescape(fields.next()?);
        let v = match fields.next()?.split_at_checked(1)? {
            ("s", s) => Value::Str(unescape(s)),
            ("i", i) => Value::Int(i.parse().ok()?),
            ("b", b) => Value::Bool(b.parse().ok()?),
            _ => return None,
        };
        Some(Datom { e, a, v })
    }).collect())
}

fn escape(s: &str) -> String {
    s.replace('\\', "\\\\").replace('\t', "\\t").replace('\n', "\\n")
}

fn unescape(s: &str) -> String {
    s.split("\\\\").map(|p| p.replace("\\t", "\t").replace("\\n", "\n")).collect::<Vec<_>>().join("\\")
}
