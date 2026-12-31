# Solar still with paraffin + graphene nanoplatelet storage

Transient simulation of a double-slope basin solar still at Pantnagar
(29.02 N, 79.49 E) with a phase-change storage layer beneath the basin.
Five configurations are compared:

| Case | Storage layer under the basin |
|---|---|
| 1 | None (insulation directly under the basin) |
| 2 | Pure paraffin |
| 3 | Paraffin + 1 wt% graphene nanoplatelets (GNP) |
| 4 | Paraffin + 3 wt% GNP |
| 5 | Paraffin + 5 wt% GNP |

Course project for TME 446 Applications of Solar Energy. The model is based on the
course-provided double-slope still model (`dsss_pcm_nanopcm_10h.m`) and keeps its
heat- and mass-transfer equations and solver settings.

## Requirements

MATLAB (any recent release) or GNU Octave 6 or newer. No toolboxes are needed.

## How to run

1. Put `paraffin_graphene_still.m`, `weather_summer.csv` and `weather_winter.csv` in one folder.
2. Make that folder the current folder in MATLAB or Octave.
3. Run:

   ```matlab
   results = paraffin_graphene_still;
   ```

Everything is written to `outputs/`. Step-by-step instructions, reference results
and troubleshooting are in `RUNBOOK.md`.

## What the code does

| Run set | Folder | Content |
|---|---|---|
| 1 | `outputs/1_base` | Clearest summer day and clearest winter day, all five cases, 24 h from 09:00. Radiation (I-t graph and solar angles), composite properties, productivity (09:00-19:00 and 24 h), water, glass, basin and PCM temperatures, liquid fraction, energy breakdown and efficiency, melting and freezing times, sunshine vs after-sunset production, radiation check against reanalysis data |
| 2 | `outputs/2_sensitivity` | Summer day: water-depth sweep (0.5-5 cm) and one-at-a-time changes to seven inputs, with a tornado chart |
| 3 | `outputs/3_low_melt` | Both days repeated with a lower-melting paraffin (42-46 C) |
| 4 | `outputs/4_three_days` | Three consecutive clear days per season, run continuously for 72 h |
| 5 | `outputs/5_optimisation` | Optimum water depth and PCM mass: 24 h distillate of all cases for water depths of 0.5-5 cm; PCM mass sweep (0.5-15 kg) at a fixed water depth of 1, 3 and 5 cm on the summer day and 1 cm on the winter day, compared with the still without PCM at the same depth; optimum PCM mass (most distillate after sunset) and layer thickness for each GNP content; 1, 3 and 5 wt% GNP at the optimum mass of pure paraffin; largest mass that melts completely; best combination at each depth |

Run set 5 adds about 70 to 85 minutes to the run. Set `p.runOptimisation = false` in
`defaultParameters` to skip it.

In the output tables, `PCM_mass_kg` is the mass of storage material,
`Water_mass_in_basin_kg` is the water held in the basin, and every `Distillate_..._kg`
column is water collected over the period named in the heading.

Built-in checks: an energy balance over every run (stored-energy change against
absorbed solar minus losses) and a repeat of the 5 wt% case with a four times
smaller maximum time step.

## Input data

- `weather_summer.csv`, `weather_winter.csv`: hourly air temperature (2 m), wind speed
  (10 m), global horizontal radiation and cloud cover for 1 May-15 June 2026 and
  1 December 2025-31 January 2026, from the ERA5 reanalysis via the Open-Meteo
  historical weather API (grid point 29.00 N, 79.47 E, 233 m). Radiation in the
  model is calculated for a clear sky; the reanalysis radiation is used only to pick
  the clearest days and to check the calculated curve.
- To use other dates, download the same four hourly variables from Open-Meteo in CSV
  format with the timezone set to Asia/Kolkata, or set `p.chosenDates` in
  `defaultParameters`.

## Main assumptions

- Still geometry, optical properties, heat-transfer coefficients and paraffin
  properties are the base-model values (paraffin: 800 kg/m3, 2000 J/(kg K),
  0.20 W/(m K), 200 kJ/kg, melting range 52-60 C).
- The same storage mass (5.577 kg) is used in every PCM case in run sets 1-4.
- Optimum PCM mass (run set 5, summer day): the mass that gives the most distillate
  after sunset, to the nearest 0.5 kg. The 24 h total is always listed beside it,
  because the still without PCM gives the highest 24 h total.
- Largest fully melted mass (run set 5): found by halving the interval between the last
  swept mass that melts completely and the next one, four times.
- Composite conductivity follows the measured linear trend reported by Kim and Drzal
  (2009) for paraffin with graphite nanoplatelets, applied as a ratio to the base
  paraffin conductivity. Maxwell's formula is reported for comparison only.
- GNP density 2200 kg/m3; GNP specific heat 710 J/(kg K) (graphite value).
- Latent heat is reduced by mass dilution only, and the melting range is unchanged.
- Clear-sky radiation (Hottel model); sky temperature 10 K below ambient.
- Initial temperatures equal the ambient temperature at 09:00.
- The 10 m wind speed is used directly in h = 5.7 + 3.8 v.

## References

- Hottel, H. C. (1976). A simple model for estimating the transmittance of direct solar
  radiation through clear atmospheres. Solar Energy, 18, 129-134.
- Dunkle, R. V. (1961). Solar water distillation: the roof type still and a multiple
  effect diffusion still. International Developments in Heat Transfer, ASME, 895-902.
- Kim, S. and Drzal, L. T. (2009). High latent heat storage and high thermal conductive
  phase change materials using exfoliated graphite nanoplatelets. Solar Energy
  Materials and Solar Cells, 93, 136-142.
- Tselepi, M., Prouskas, C., Papageorgiou, D. G., Lagaris, I. E. and Evangelakis, G. A.
  (2022). Graphene-based phase change composite nano-materials for thermal storage
  applications. Energies, 15(3), 1192.
- Hersbach, H. et al. (2020). The ERA5 global reanalysis. Quarterly Journal of the Royal
  Meteorological Society, 146, 1999-2049.
- Zippenfenig, P. (2023). Open-Meteo.com Weather API. Zenodo.

## Limitations

Lumped (single-temperature) basin, water, glass and PCM nodes; no internal PCM
temperature gradients or natural convection; both glass covers share one
temperature; clear-sky radiation on every simulated day; results are not validated
against measurements.

## Use of AI tools

Claude, an AI tool made by Anthropic, was used to help write the code. The team
ran all of the code on its own computer.
