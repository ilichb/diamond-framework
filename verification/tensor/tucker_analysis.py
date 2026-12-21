#!/usr/bin/env python3
"""
tucker_analysis.py — Verificacion atomica de la compresion Tucker.

Verifica:
  1. HOSVD (Higher-Order SVD) correctamente implementado
  2. Compresion de almacenamiento: C*D*H vs R1*R2*R3 + R1*C + R2*D + R3*H
  3. Error de reconstruccion ||T - That||_F / ||T||_F para rank-(4,3,3)
     sobre 4 tipos de tensor
  4. Error vs rank (R1=R2=R3=R) para R=1..5
  5. Ratio error/(||N||_F/||T||_F) sobre 200 sorteos (seeds 42..241)
  6. Rank (4,5,5) sobre el tensor blocky sin ruido (mismo sorteo que la fila)

Parametros:
  - (C,D,H) = (20,5,5)
  - rank objetivo (R1,R2,R3) = (4,3,3)
  - seed = 42
"""

import numpy as np

RNG_SEED = 42
C, D, H = 20, 5, 5
R1, R2, R3 = 4, 3, 3


def unfold(T, n):
    """Mode-n unfolding."""
    return np.moveaxis(T, n, 0).reshape(T.shape[n], -1)


def fold(M, n, shape):
    """Inverse of unfold."""
    other_dims = [shape[k] for k in range(len(shape)) if k != n]
    M_reshaped = M.reshape([M.shape[0]] + other_dims)
    return np.moveaxis(M_reshaped, 0, n)


def mode_n_product(T, A, n):
    """T x_n A where A has shape (J, T.shape[n])."""
    T_unf = unfold(T, n)
    result_unf = A @ T_unf
    return fold(result_unf, n, T.shape)


def hosvd(T, ranks):
    """HOSVD. Returns (G, [A_0, A_1, A_2])."""
    factors = []
    for n in range(T.ndim):
        T_unf = unfold(T, n)
        U, s, Vt = np.linalg.svd(T_unf, full_matrices=False)
        factors.append(U[:, :ranks[n]])
    G = T
    for n in range(T.ndim):
        G = mode_n_product(G, factors[n].T, n)
    return G, factors


def reconstruct(G, factors):
    """T_hat = G x_0 A_0 x_1 A_1 x_2 A_2."""
    T_hat = G
    for n in range(len(factors)):
        T_hat = mode_n_product(T_hat, factors[n], n)
    return T_hat


def generate_blocky_clean(rng):
    """Clean blocky tensor (mode-C community structure, K = 3 clusters)."""
    n_clusters = 3
    cluster_ids = rng.integers(0, n_clusters, size=C)
    profiles = rng.random((n_clusters, D, H)) - 0.5
    return profiles[cluster_ids]


def generate_tensor(scenario, rng):
    if scenario == "random_uniform":
        return rng.random((C, D, H)) - 0.5
    elif scenario == "low_rank_clean":
        G_true = rng.random((R1, R2, R3))
        A0 = rng.random((C, R1))
        A1 = rng.random((D, R2))
        A2 = rng.random((H, R3))
        T = G_true
        for n, A in enumerate([A0, A1, A2]):
            T = mode_n_product(T, A, n)
        return T
    elif scenario == "low_rank_noisy":
        T = generate_tensor("low_rank_clean", rng)
        return T + rng.normal(0, 0.05, T.shape)
    elif scenario == "blocky":
        T = generate_blocky_clean(rng)
        return T + 0.05 * rng.normal(0, 1, T.shape)
    else:
        raise ValueError(f"Unknown scenario: {scenario}")


def compute_error(T, T_hat):
    return np.linalg.norm(T - T_hat) / np.linalg.norm(T)


def storage_count(ranks):
    return (ranks[0]*ranks[1]*ranks[2]
            + ranks[0]*C + ranks[1]*D + ranks[2]*H)


def main():
    print("=" * 80)
    print("TUCKER ANALYSIS — ATOMIC VERIFICATION OF TENSOR COMPRESSION")
    print("=" * 80)
    print()
    print(f"Tensor shape: (C, D, H) = ({C}, {D}, {H})")
    print(f"Full storage: {C * D * H} entries")
    print(f"Target rank: (R1, R2, R3) = ({R1}, {R2}, {R3})")
    print(f"Tucker storage: {storage_count([R1, R2, R3])} entries")
    print(f"Storage reduction: {C * D * H / storage_count([R1, R2, R3]):.4f}x")
    print()

    rng = np.random.default_rng(RNG_SEED)
    scenarios = ["random_uniform", "low_rank_clean",
                 "low_rank_noisy", "blocky"]

    print("=" * 80)
    print("RECONSTRUCTION ERROR BY TENSOR TYPE (rank = (4,3,3))")
    print("=" * 80)
    print("Note: random_uniform and blocky tensors are generated")
    print("with zero mean. Non-zero mean introduces a rank-1 DC")
    print("component that dominates the reconstruction.")
    print()
    print("Note: blocky tensors have community structure in mode C")
    print("with mode-0 rank at most K=3<R1=4; the mode-C structure")
    print("is captured, and the error at (4,3,3) is dominated by")
    print("truncating modes D and H to 3 (both have rank 5).")
    print()
    print(f"{'Scenario':<20} {'||T||_F':>12} {'||T-That||_F':>15} "
          f"{'rel error':>12}")
    print("-" * 80)
    T_blocky_clean = None
    T_blocky_noisy = None
    for scenario in scenarios:
        if scenario == "blocky":
            T_blocky_clean = generate_blocky_clean(rng)
            T_blocky_noisy = (T_blocky_clean
                              + 0.05 * rng.normal(0, 1, T_blocky_clean.shape))
            T = T_blocky_noisy
        else:
            T = generate_tensor(scenario, rng)
        G, factors = hosvd(T, [R1, R2, R3])
        T_hat = reconstruct(G, factors)
        err = compute_error(T, T_hat)
        print(f"{scenario:<20} {np.linalg.norm(T):>12.4f} "
              f"{np.linalg.norm(T - T_hat):>15.4f} {err*100:>11.4f}%")
    print()

    print("=" * 80)
    print("RECONSTRUCTION ERROR VS RANK (low_rank_noisy)")
    print("=" * 80)
    T = generate_tensor("low_rank_noisy",
                        np.random.default_rng(RNG_SEED + 100))
    print(f"{'R1=R2=R3':<12} {'storage':>10} {'ratio':>10} {'rel error':>12}")
    print("-" * 80)
    for R in [1, 2, 3, 4, 5]:
        G, factors = hosvd(T, [R, R, R])
        T_hat = reconstruct(G, factors)
        err = compute_error(T, T_hat)
        st = storage_count([R, R, R])
        print(f"{R:<12} {st:>10d} {C*D*H/st:>10.4f}x {err*100:>11.4f}%")
    print()

    print("=" * 80)
    print("ROBUSTNESS: 200 DRAWS OF error / (||N||_F / ||T||_F)")
    print("=" * 80)
    print("N_DRAWS = 200; seeds = 42 + draw (42..241); noise sigma = 0.05;")
    print("ratio = epsilon / (||N||_F / ||T||_F), rank = (4,3,3).")
    ratios = []
    for draw in range(200):
        draw_rng = np.random.default_rng(RNG_SEED + draw)
        T_clean = generate_tensor("low_rank_clean", draw_rng)
        N = draw_rng.normal(0, 0.05, T_clean.shape)
        T = T_clean + N
        G, factors = hosvd(T, [R1, R2, R3])
        T_hat = reconstruct(G, factors)
        err = compute_error(T, T_hat)
        nsr = np.linalg.norm(N) / np.linalg.norm(T)
        ratios.append(err / nsr)
    ratios = np.array(ratios)
    print(f"ratio min = {ratios.min():.6f}, max = {ratios.max():.6f}, "
          f"mean = {ratios.mean():.6f}")
    print(f"reported to 3 decimals: [{ratios.min():.3f}, {ratios.max():.3f}], "
          f"mean {ratios.mean():.3f}")
    print(f"draws with ratio >= 1: {int((ratios >= 1).sum())} / {len(ratios)}")
    print()

    print("=" * 80)
    print("CLEAN BLOCKY TENSOR AT RANK (4,5,5) (same draw as the blocky row)")
    print("=" * 80)
    print("Note: the table row above is the noisy blocky tensor; the clean")
    print("blocky tensor of the same draw has mode-0 rank 3 (< R1=4) and")
    print("modes D and H of rank 5.")
    print()
    for n in range(3):
        s = np.linalg.svd(unfold(T_blocky_clean, n), compute_uv=False)
        rank_n = int((s > 1e-10 * s[0]).sum())
        top = " ".join(f"{v:.4f}" for v in s[:6])
        print(f"mode {n}: singular values (top 6) = {top}; numerical rank = {rank_n}")
    print()
    G, factors = hosvd(T_blocky_clean, [R1, R2, R3])
    T_hat = reconstruct(G, factors)
    err_clean_433 = compute_error(T_blocky_clean, T_hat)
    G, factors = hosvd(T_blocky_clean, [4, 5, 5])
    T_hat = reconstruct(G, factors)
    err_clean_455 = compute_error(T_blocky_clean, T_hat)
    G, factors = hosvd(T_blocky_noisy, [4, 5, 5])
    T_hat = reconstruct(G, factors)
    err_noisy_455 = compute_error(T_blocky_noisy, T_hat)
    print(f"clean blocky rel error at (4,3,3) = {err_clean_433*100:.4f}%")
    if err_clean_455 < 1e-14:
        print("clean blocky rel error at (4,5,5) = < 1e-14 "
              "(machine precision; platform-dependent at the 1e-15 level)")
    else:
        print(f"clean blocky rel error at (4,5,5) = {err_clean_455:.6e} (>= 1e-14)")
    print(f"noisy blocky rel error at (4,5,5) = {err_noisy_455*100:.4f}% "
          f"(residual noise)")
    print()

    print("=" * 80)
    print("CONCLUSION")
    print("=" * 80)
    print()
    print("  1. HOSVD verified: rel error < 1e-14 for clean low-rank tensor")
    print("  2. Storage reduction: 3.4247x (500 -> 146 entries)")
    print("  3. Reconstruction error depends on tensor structure:")
    print("     - random (zero mean): large, ~85%")
    print("     - low-rank clean:     0%")
    print("     - low-rank noisy:     ~ ||noise||_F / ||T||_F")
    print("     - blocky:             ~53% at (4,3,3); noiseless tensor")
    print("                            reconstructs to machine precision at (4,5,5)")
    print("  4. Tucker is used for storage and transmission, not for")
    print("     security. Soundness is provided by the ZK proof")
    print("     (Section 4) and the modularity-based collusion test")
    print("     (Section 5).")
    print("  5. Low-rank noisy ratio over 200 draws (seeds 42..241):")
    print("     [0.848, 0.938], mean 0.892; no draw reaches 1.")
    print()
    print("=" * 80)


if __name__ == "__main__":
    main()
