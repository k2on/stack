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

/// The facts of a log from position `from` on. `id` names the log, so a
/// replica can tell a new log (e.g. after a page reload) from the one it holds.
#[derive(Clone, Debug, Default)]
pub struct Patch {
    pub id: u64,
    pub from: usize,
    pub datoms: Vec<Datom>,
}

impl Db {
    pub fn patch(&self, id: u64, from: usize) -> Patch {
        Patch { id, from, datoms: self.0.get(from..).unwrap_or_default().to_vec() }
    }
}

/// What peers send each other: a request for the whole log, or part of one.
#[derive(Clone, Debug)]
pub enum Message {
    Pull,
    Patch(Patch),
}

/// The log being shared. Each update returns the patch to send.
#[derive(Clone, Debug, Default)]
pub struct Source {
    pub id: u64,
    pub db: Db,
}

impl Source {
    pub fn update(&self, f: impl FnOnce(&Db) -> Db) -> (Source, Message) {
        let next = Source { id: self.id, db: f(&self.db) };
        let patch = next.db.patch(self.id, self.db.0.len());
        (next, Message::Patch(patch))
    }

    pub fn answer(&self, message: &Message) -> Option<Message> {
        match message {
            Message::Pull => Some(Message::Patch(self.db.patch(self.id, 0))),
            Message::Patch(_) => None,
        }
    }
}

/// A copy of another log, kept up to date by applying its patches.
#[derive(Clone, Debug, Default)]
pub struct Replica {
    pub id: u64,
    pub db: Db,
}

impl Replica {
    /// Patches for another log only apply from the start; patches that would
    /// leave a gap are ignored.
    pub fn apply(&self, patch: &Patch) -> Replica {
        let base: &[Datom] = if patch.id == self.id { &self.db.0 } else { &[] };
        match base.get(..patch.from) {
            Some(kept) => Replica { id: patch.id, db: Db(kept.iter().chain(&patch.datoms).cloned().collect()) },
            None => self.clone(),
        }
    }

    pub fn receive(&self, message: &Message) -> Replica {
        match message {
            Message::Patch(patch) => self.apply(patch),
            Message::Pull => self.clone(),
        }
    }
}

pub fn encode(message: &Message) -> String {
    let Message::Patch(patch) = message else { return "pull\n".into() };
    let datoms = patch.datoms.iter().map(|d| {
        let v = match &d.v { Value::Str(s) => format!("s{}", escape(s)), Value::Int(i) => format!("i{i}"), Value::Bool(b) => format!("b{b}") };
        format!("{}\t{}\t{v}\n", d.e, escape(&d.a))
    });
    format!("patch\t{}\t{}\n", patch.id, patch.from) + &datoms.collect::<String>()
}

pub fn decode(s: &str) -> Option<Message> {
    let mut lines = s.lines();
    let header = lines.next()?;
    if header == "pull" { return Some(Message::Pull) }
    let (id, from) = header.strip_prefix("patch\t")?.split_once('\t')?;
    let datoms = lines.map(|line| {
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
    });
    Some(Message::Patch(Patch { id: id.parse().ok()?, from: from.parse().ok()?, datoms: datoms.collect::<Option<_>>()? }))
}

fn escape(s: &str) -> String {
    s.replace('\\', "\\\\").replace('\t', "\\t").replace('\n', "\\n")
}

fn unescape(s: &str) -> String {
    s.split("\\\\").map(|p| p.replace("\\t", "\t").replace("\\n", "\n")).collect::<Vec<_>>().join("\\")
}
