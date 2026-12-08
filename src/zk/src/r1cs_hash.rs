//! Serialize the M4d R1CS canonically and print its SHA-256.
//!
//! This is a measurement tool, not a circuit change. It synthesizes the same
//! fixture the admission key uses, extracts the constraint matrices and hashes a
//! canonical byte encoding (dimensions, every row length, every coefficient's
//! canonical field encoding and every variable index).
//!
//! The result is a candidate: T1-M2/P-12 decide whether the circuit is frozen.

use ark_bn254::Fr;
use ark_ff::PrimeField;
use ark_relations::gr1cs::{ConstraintSynthesizer, ConstraintSystem};
use sha2::{Digest, Sha256};

use avip_zk_prover::{admission, fixture};

fn push_usize(out: &mut Vec<u8>, value: usize) {
    out.extend_from_slice(&(value as u64).to_le_bytes());
}

fn write_matrix<F: PrimeField>(out: &mut Vec<u8>, matrix: &[Vec<(F, usize)>]) {
    push_usize(out, matrix.len());
    for row in matrix {
        push_usize(out, row.len());
        for (coefficient, index) in row {
            let mut encoded = Vec::new();
            coefficient
                .serialize_compressed(&mut encoded)
                .expect("field element serializes");
            push_usize(out, encoded.len());
            out.extend_from_slice(&encoded);
            push_usize(out, *index);
        }
    }
}

fn hex(bytes: &[u8]) -> String {
    let mut out = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        out.push_str(&format!("{byte:02x}"));
    }
    out
}

fn main() {
    let validators = fixture::validators();
    let norms = fixture::tensor().entries().to_vec();
    let circuit = admission::circuit_for(
        &validators,
        &norms,
        fixture::ADMISSION_INDEX,
        fixture::ADMISSION_EPOCH,
    );

    let cs = ConstraintSystem::<Fr>::new_ref();
    circuit
        .generate_constraints(cs.clone())
        .expect("the fixture statement satisfies the circuit");
    cs.finalize();

    let matrices = cs.to_matrices().expect("the circuit has matrices");
    let mut bytes = Vec::new();
    push_usize(&mut bytes, cs.num_instance_variables());
    push_usize(&mut bytes, cs.num_witness_variables());
    push_usize(&mut bytes, cs.num_constraints());
    push_usize(&mut bytes, matrices.len());

    let mut non_zero = 0usize;
    for predicate_matrices in matrices.values() {
        push_usize(&mut bytes, predicate_matrices.len());
        for matrix in predicate_matrices {
            for row in matrix {
                non_zero += row.len();
            }
            write_matrix(&mut bytes, matrix);
        }
    }

    let digest = Sha256::digest(&bytes);
    println!("circuit=m4d");
    println!("r1cs_sha256={}", hex(&digest));
    println!("constraints={}", cs.num_constraints());
    println!("instance_variables={}", cs.num_instance_variables());
    println!("witness_variables={}", cs.num_witness_variables());
    println!("non_zero_coefficients={non_zero}");
    println!("statement=[statementRoot,epoch,validator,certifiedNorm]");
    println!("public_inputs=4");
    println!("max_norm_contract=18446744073709551616");
    println!("fixture_index={}", fixture::ADMISSION_INDEX);
    println!("fixture_epoch={}", fixture::ADMISSION_EPOCH);
}
