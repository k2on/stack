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
    pub a: &'static str,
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
