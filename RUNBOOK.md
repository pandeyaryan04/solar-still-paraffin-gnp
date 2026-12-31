# Runbook: solar still with paraffin + graphene nanoplatelet storage

This runbook explains how to run the simulation and check its results.
TME 446 Applications of Solar Energy, open project.

## 1. Contents

| File or folder | What it is |
|---|---|
| `paraffin_graphene_still.m` | The complete simulation (one MATLAB function file with sub-functions) |
| `weather_summer.csv` | Hourly weather, 1 May-15 June 2026 (ERA5 reanalysis via Open-Meteo) |
| `weather_winter.csv` | Hourly weather, 1 December 2025-31 January 2026 (same source) |
| `README.md` | Short description of the model, inputs, assumptions and references |
| `RUNBOOK.md` / `RUNBOOK.pdf` | This document |
| `outputs/` | Tables and figures from a complete run, included so they can be viewed without running the code (`results.mat` is left out to keep the download small; it is written again when the code runs) |

## 2. Requirements

- MATLAB (base MATLAB only, no toolboxes), or GNU Octave 6 or newer.
- The code was tested with GNU Octave 8.4.0. It uses only standard MATLAB functions
  (`ode15s`, `interp1`, `trapz`, `datenum`, `print`).
- About 30 MB of free disk space for the outputs.

## 3. Running in MATLAB

1. Unzip the folder.
2. Open MATLAB.
3. In the **Current Folder** panel, open the unzipped folder (the one that contains
   `paraffin_graphene_still.m`).
4. In the Command Window, type:

   ```matlab
   results = paraffin_graphene_still;
   ```

5. Press Enter and wait until the line `All outputs saved in: ...` appears.

## 4. Running in GNU Octave

1. Install GNU Octave from https://octave.org/download (default options).
2. Unzip the folder.
3. Open **Octave (GUI)**.
4. In the **File Browser** panel, open the unzipped folder.
5. In the Command Window, type:

   ```matlab
   results = paraffin_graphene_still;
   ```

6. Press Enter and wait until the line `All outputs saved in: ...` appears.

A complete run takes 90 to 110 minutes in GNU Octave on the test machine; run set 5
(optimisation) takes about 70 to 85 of those minutes. To skip run set 5, set
`p.runOptimisation = false;` in `defaultParameters` (the rest then takes about
23 minutes). Progress is printed in the Command Window after each run set.

## 5. What the program does

| Step | Output folder | Content |
|---|---|---|
| Composite properties | `outputs/1_base` | Density, specific heat, conductivity (measured trend and Maxwell), latent heat, layer thickness and basin-PCM conductance at 0, 1, 3 and 5 wt% GNP |
| 1. Base runs | `outputs/1_base` | Clearest summer and winter day; five cases; 24 h from 09:00; radiation and solar angles (I-t graph); yield for 09:00-19:00 and 24 h; water, glass, basin and PCM temperatures; liquid fraction; energy breakdown and efficiency; melting and freezing times; sunshine vs after-sunset production; radiation check against reanalysis data |
| 2. Sensitivity | `outputs/2_sensitivity` | Water depth 0.5-5 cm and one-at-a-time changes to seven inputs on the summer day; tornado chart |
| 3. Low-melting paraffin | `outputs/3_low_melt` | Both days repeated with a 42-46 °C paraffin |
| 4. Three days | `outputs/4_three_days` | Three consecutive clear days per season, 72 h continuous runs |
| 5. Optimisation | `outputs/5_optimisation` | 24 h distillate of all cases for water depths of 0.5-5 cm: `depth_sweep_all_cases.csv`; PCM mass sweep (0.5-15 kg) at 1, 3 and 5 cm water depth (summer day) and at 1 cm (winter day), with the still without PCM as the first row at each depth: `mass_sweep_summer.csv`, `mass_sweep_winter.csv`; optimum PCM mass (most distillate after sunset, summer day) and layer thickness for each GNP content: `optimum_pcm_mass.csv`; 1, 3 and 5 wt% GNP at the optimum mass of pure paraffin: `gnp_at_paraffin_optimum_mass.csv`; all masses run in the search: `optimum_search.csv`; largest mass that melts completely: `largest_fully_melted_mass.csv`; best combination at each depth: `best_combinations_summer.csv` |

All tables are CSV files with units in the column names. `PCM_mass_kg` is the mass of
storage material, `Water_mass_in_basin_kg` is the water held in the basin, and every
`Distillate_..._kg` column is water collected over the period named in the heading.
`GNP_wt_pct = -1` marks the still without PCM. All figures are PNG files.
`outputs/results.mat` holds every result in one MATLAB structure.

## 6. Checking the run

The Command Window shows two automatic checks for each day:

- `Energy-balance residual max ...`: the difference between stored-energy change and
  absorbed solar minus losses, as a percentage of absorbed solar energy. It should be
  below 0.001 %.
- `Step check ...`: the change in 24 h yield of the 5 wt% case when the maximum time
  step is cut from 60 s to 15 s. It should be 0.0000 %.

Reference results from the test run (24 h distillate, kg per still):

| Case | Summer, 27 May 2026 | Winter, 21 January 2026 |
|---|---|---|
| Without PCM | 3.5263 | 1.3394 |
| Pure paraffin | 3.3219 | 1.3098 |
| Paraffin + 1 wt% GNP | 3.3266 | 1.3100 |
| Paraffin + 3 wt% GNP | 3.3338 | 1.3106 |
| Paraffin + 5 wt% GNP | 3.3395 | 1.3110 |

Run set 5, optimum PCM mass at 1 cm water depth, summer day
(`outputs/5_optimisation/optimum_pcm_mass.csv`):

| Case | Optimum mass (kg) | Layer thickness (mm) | 24 h distillate (kg) | Distillate after sunset (kg) | Distillate after sunset at 10 kg (kg) |
|---|---|---|---|---|---|
| Without PCM | - | - | 3.5263 | 0.3462 | - |
| Pure paraffin | 10.0 | 20.8 | 3.1695 | 0.7809 | 0.7809 |
| Paraffin + 1 wt% GNP | 11.0 | 22.8 | 3.1438 | 0.8261 | 0.7959 |
| Paraffin + 3 wt% GNP | 12.5 | 25.5 | 3.1097 | 0.8915 | 0.7981 |
| Paraffin + 5 wt% GNP | 14.5 | 29.2 | 3.0800 | 0.9381 | 0.7922 |

On the winter day no mass melts completely, so the winter rows of
`largest_fully_melted_mass.csv` are empty (NaN). This is a result, not an error.

Small differences in the last digit between MATLAB and Octave are possible because
the two solvers are implemented differently.

## 7. Changing the inputs

All inputs are in the sub-function `defaultParameters` near the top of the file.

- **Fixed dates instead of the clearest days:** set, for example,
  `p.chosenDates = {[2026 5 20],[2026 1 10]};`
- **Other weather periods:** download hourly `temperature_2m`, `wind_speed_10m`,
  `shortwave_radiation` and `cloud_cover` from the Open-Meteo historical weather API
  in CSV format, with the time zone set to Asia/Kolkata, and replace the two weather
  files (keep the file names, or change `p.weatherFiles`).
- **Optimisation sweep:** change `p.optDepthsAll`, `p.optDepths`, `p.optMasses`,
  `p.optMassesWinter`, `p.optHalvings` and `p.optStep`.
- **GNP loadings:** change `p.gnpFractions` (mass fractions, e.g. `[0.01 0.03 0.05]`).
- **Paraffin properties, still geometry, coefficients:** change the corresponding
  `p.` values. All values are in SI units.

## 8. Troubleshooting

| Message | Cause and fix |
|---|---|
| `Cannot open weather file weather_summer.csv` | The current folder is not the unzipped folder. Change to it and run again. |
| `No "time" header in ...` | The weather file is not an Open-Meteo hourly CSV. Download it again as in section 7. |
| `Undefined function 'paraffin_graphene_still'` | The current folder does not contain the `.m` file. |
| Figures not visible | Figures are saved as PNG files and are not shown on screen. Open them from `outputs/`. |
