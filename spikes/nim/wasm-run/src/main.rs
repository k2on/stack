//! Runs app.wasm in the wasmi interpreter, one event per stdin line.
use std::io::BufRead;
use wasmi::{Engine, Linker, Memory, Module, Store, TypedFunc};

fn main() {
    let wasm = std::fs::read(std::env::args().nth(1).unwrap()).unwrap();
    let engine = Engine::default();
    let module = Module::new(&engine, &wasm[..]).unwrap();
    eprintln!("imports: {:?}", module.imports().map(|i| format!("{}::{}", i.module(), i.name())).collect::<Vec<_>>());
    let mut store = Store::new(&engine, ());
    let instance = Linker::<()>::new(&engine).instantiate_and_start(&mut store, &module).unwrap();
    let memory: Memory = instance.get_memory(&store, "memory").unwrap();
    let alloc: TypedFunc<u32, u32> = instance.get_typed_func(&store, "alloc").unwrap();
    let step: TypedFunc<(u32, u32), u64> = instance.get_typed_func(&store, "step").unwrap();
    for line in std::io::stdin().lock().lines() {
        let input = line.unwrap();
        let ptr = alloc.call(&mut store, input.len() as u32).unwrap();
        memory.write(&mut store, ptr as usize, input.as_bytes()).unwrap();
        let out = step.call(&mut store, (ptr, input.len() as u32)).unwrap();
        let bytes = &memory.data(&store)[(out >> 32) as usize..][..(out & 0xffff_ffff) as usize];
        println!("{}\n====", String::from_utf8_lossy(bytes));
    }
    eprintln!("memory pages at end: {}", memory.size(&store));
}
