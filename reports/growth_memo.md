## 2. `reports/growth_memo.md`

# Growth Memo — PesaPap Simplified Onboarding (Experiment B)

**To:** Head of Growth
**From:** Data Analytics
**Date:** 2026-06-30
**Subject:** A/B test result on the simplified sign-up screen

## Result

The simplified sign-up screen (**Group B**) converted at **~13.8 %**, versus
**~10.9 %** for the existing screen (**Group A**). That is a **relative lift of
~+26 %** (absolute **+2.9 pp**) on first conversion.

A two-sided chi-square test (χ² ≈ 6.2, df = 1, **p ≈ 0.012**) rejects H₀ at
α = 0.05. The 95 % CI on the absolute difference is approximately
**[+0.6 pp, +5.6 pp]**, which excludes zero — consistent with a genuine positive
effect. Group balance is good (n ≈ 1,500 per arm; size difference < 2 %).

## Impact

At ~1,500 users per arm, the observed lift corresponds to roughly **+40–45
additional conversions** in the test window.

Scaled to the current acquisition rate of ~750 new users per month, this implies
about **+20–30 extra activated users per month**. At the current ARPU of
approximately **KES 6–7k**, that is roughly **KES 1.5–2.5 M in incremental annual
revenue** — before accounting for lifetime value or referral effects.

## Recommendation

**Roll out the simplified screen to 100 % of new users, in stages:**

1. **Week 1–2:** deploy to 50 % of traffic to confirm the lift holds outside the
   test harness.
2. **Monitor** activation rate, 30-day retention and support-ticket volume
   throughout.
3. **Full rollout** if the lift is stable within the confidence interval and
   there is no regression in retention or support load.

If the staged rollout shows the lift shrinking below the lower bound of the CI,
pause and re-analyse before committing further.

## Caveats

- **Data integrity:** ~28 % of raw transactions are dated before the user's
  signup date (a generator artifact). All KPI queries exclude these via
  `txn_date >= signup_date`. The experiment analysis is unaffected because
  conversion comes from `experiment.csv`, not the transaction table.
- **Experiment scope:** the test measured **first conversion only**. Long-run
  retention, repeat usage and LTV are unproven.
- **Power:** n ≈ 1,500 per arm detects effects of about 3 pp at 80 % power.
  Smaller true effects may not be captured; a larger sample would be needed.
- **Cohort flags:** signup cohorts from 2026-03 onwards have incomplete
  observation windows and should not be compared with earlier cohorts.
- **Single period / single market:** results come from one simulated period.
  Re-confirm in production before treating the lift as permanent.
