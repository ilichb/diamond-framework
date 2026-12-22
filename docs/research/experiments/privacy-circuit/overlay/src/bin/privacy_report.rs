//! Privacy prototype measurement: M4d vs a norm-private admission circuit.
use std::time::Instant;
use avip_zk_prover::{admission, fixture, native, privacy};

fn main() {
    let validators = fixture::validators();
    let norms = fixture::tensor().entries().to_vec();
    let idx = fixture::ADMISSION_INDEX;
    let epoch = fixture::ADMISSION_EPOCH;

    let t0 = Instant::now();
    let pub_m = admission::measure(&validators, &norms, idx, epoch);
    let pub_elapsed = t0.elapsed();

    let t1 = Instant::now();
    let priv_m = privacy::measure(&validators, &norms, idx, epoch);
    let priv_elapsed = t1.elapsed();

    println!("privacy admission prototype — M4d (public norm) vs norm-private");
    println!("fixture: N={} entries, admission index={}, epoch={}", fixture::N, idx, epoch);
    println!();
    println!("M4d public norm:");
    println!("  constraints           = {}", pub_m.constraints);
    println!("  instance variables    = {}", pub_m.instance_variables);
    println!("  witness variables     = {}", pub_m.witness_variables);
    println!("  ic length             = {}", pub_m.ic);
    println!("  verifies              = {}", pub_m.verifies);
    println!("  binding (4 words)     = {:?}", pub_m.binding);
    println!("  setup_time            = {:?}", pub_m.setup_time);
    println!("  prove_time            = {:?}", pub_m.prove_time);
    println!("  measure wall time     = {:?}", pub_elapsed);
    println!();
    println!("Norm-private threshold (public [root, epoch, validator]):");
    println!("  constraints           = {}", priv_m.constraints);
    println!("  instance variables    = {}", priv_m.instance_variables);
    println!("  witness variables     = {}", priv_m.witness_variables);
    println!("  ic length             = {}", priv_m.ic);
    println!("  verifies              = {}", priv_m.verifies);
    println!("  binding (3 words)     = {:?}", priv_m.binding);
    println!("  setup_time            = {:?}", priv_m.setup_time);
    println!("  prove_time            = {:?}", priv_m.prove_time);
    println!("  measure wall time     = {:?}", priv_elapsed);
    println!();
    println!("delta constraints     = {}", priv_m.constraints as i64 - pub_m.constraints as i64);
    println!("delta prove_time      = {:?}", priv_m.prove_time.as_secs_f64() - pub_m.prove_time.as_secs_f64());
    println!("norm_wad (private)    = {} (public in M4d; not in statement now)", priv_m.norm_wad);
    println!();
    // Boundary: a norm below Theta_r must not satisfy the circuit.
    let low_idx = (0..fixture::N).find(|&i| norms[i] < privacy::THETA_R_WAD).expect("a below-threshold norm");
    let high_idx = (0..fixture::N).find(|&i| norms[i] >= privacy::THETA_R_WAD).expect("an above-threshold norm");
    let (low_cost, _) = native::synthesize(privacy::circuit_for(&validators, &norms, low_idx, epoch));
    let (high_cost, _) = native::synthesize(privacy::circuit_for(&validators, &norms, high_idx, epoch));
    println!("boundary test (Theta_r = {}):", privacy::THETA_R_WAD);
    println!("  below-threshold index={} norm={} satisfied={}", low_idx, norms[low_idx], low_cost.satisfied);
    println!("  above-threshold index={} norm={} satisfied={}", high_idx, norms[high_idx], high_cost.satisfied);
}
