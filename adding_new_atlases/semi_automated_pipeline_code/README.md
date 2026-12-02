# Semi-automated pipeline: custom vectorized atlases for a given segmentation

While this package comes with [sixteen subcortical and cerebellar atlases](https://anniegbryant.github.io/subcortex_visualization/atlas_info/), you can add any new segmentation (cortical or non-cortical) by converting your volumetric atlas into a two-dimensional scalable vector graphic (SVG) scaffold.
This scaffold can then be used with the same `plot_subcortical_data` function as the pre-packaged atlases.

This folder contains the **semi-automated pipeline**, which uses Python scripts to automatically trace per-region surface meshes, rendered by the fantastic [YABplot](https://github.com/teanijarv/yabplot) package, into SVGs using the [Potrace](http://potrace.sourceforge.net/) algorithm, as implemented in the [potracer](https://github.com/tatarize/potrace) Python package.
This option is (much) faster and is fully scriptable, making it a more scalable option for atlases with a moderate number of clearly separable regions.

> [!TIP]
> For atlases with many small, closely-packed nuclei, the **[manual pipeline](../manual_pipeline_code/)** (rendering a mesh in Surf Ice and tracing each region by hand in Inkscape) offers finer control.
> You can also run this semi-automated pipeline first and then touch up specific regions by hand in Inkscape (or your preferred vector graphic editing software) as a final quality control step.
> See the [custom segmentation page](https://anniegbryant.github.io/subcortex_visualization/custom_segmentation/) on the project website for a full walkthrough of both pipelines.

## Overview

The semi-automated pipeline automates the most labor-intensive part of vectorization (i.e., tracing each brain region), leaving only one manual step: defining the z-stacking (layering) order in a short CSV table (hence the description 'semi-automated').
All code for this pipeline is in this folder: [`automate_create_meshes_and_SVGs.py`](automate_create_meshes_and_SVGs.py) runs Steps 1–3, and [`call_automate_create_meshes_and_SVGs.sh`](call_automate_create_meshes_and_SVGs.sh) is a ready-to-run wrapper script (see [Running the full pipeline](#running-the-full-pipeline)).
The pipeline consists of four steps:

1. Build a per-region 3D surface mesh with `build_subcortical_atlas` from [YABplot](https://github.com/teanijarv/yabplot)
2. Render each region separately as a PNG with a transparent background
3. Automatically trace each PNG outline to an SVG using the [Potrace](http://potrace.sourceforge.net/) algorithm
4. Create region-ordering CSV files to specify the z-stacking order for proper layering in the final figure

<img src="../../docs-site/docs/images/automated_pipeline_details.png" alt="Semi-automatic pipeline overview" width="90%">

## Prerequisites

Install the required Python packages before running the pipeline:

```bash
pip install yabplot potracer svgpath2mpl lxml Pillow
```

You'll also need the `subcortex_visualization` repository cloned locally to integrate your newly vectorized atlas with package functionality (see [Installation](https://anniegbryant.github.io/subcortex_visualization/installation/)).

## Required inputs

The pipeline requires two input files:

1. **Atlas NIfTI file** (`.nii.gz`): The volumetric segmentation of your atlas in NIfTI format, where each unique integer value corresponds to a distinct region.
2. **Lookup text file** (`.txt`): A plain-text table mapping each integer region index to its name, with one entry per line in the format `<index> <region_name>`. A variety of hemisphere indicators are recognized and accepted; for example, the left hemisphere can be recognized with '-lh', '-LH', '_lh', '_LH', or '-L' at the end of the region name. The region index needs to appear in two columns, one on either side of the region name (i.e., second column in the below example).

Example lookup file contents:

```
1 hippocampus-lh 1
2 amygdala-lh 2
3 hippocampus-rh 3
4 amygdala-rh 4
```

The atlas NIfTI and lookup files should be placed together in a directory under `atlas_info/original_space/<atlas_name>/`:

```
atlas_info/
  original_space/
    My_Atlas/
      - My_Atlas.nii.gz
      - My_Atlas_lookup.txt
```

## 🧠 Step 1. Building a 3D surface mesh for each region

The first step uses `yab.build_subcortical_atlas` from [YABplot](https://github.com/teanijarv/yabplot) to extract a per-region surface mesh from the NIfTI segmentation volume.
Internally, this applies a marching cubes algorithm to identify the surface boundary of each region, followed by Laplacian mesh smoothing to reduce voxel-boundary artifacts.

Two smoothing parameters can be tuned:

- `smooth_i`: The number of Laplacian smoothing iterations (default: 20)
- `smooth_f`: Smoothing factor per iteration, between 0 and 1 (default: 0.7)

Higher values yield smoother meshes, but may erode fine details in small nuclei.
The resulting per-region meshes are saved as `.vtk` files in a `meshes/` subdirectory inside your atlas output directory.

## 🎨 Step 2. Rendering each region as a PNG

Each per-region mesh is rendered separately using `plot_subcortical` from YABplot with the `flat` lighting style and no cortical surface overlay, producing a PNG image with a transparent background.
The `flat` style produces a uniform silhouette without specular highlights, which is best for clean Potrace tracing in the next step.

Renderings are produced for all six standard views:

- `left_medial`, `left_lateral`
- `right_medial`, `right_lateral`
- `superior`, `inferior`

A composite reference image showing all regions together is also saved to the output directory, which is particularly useful as a visual guide when defining the region layering order in Step 4.

## ✏️ Step 3. Automatically tracing each PNG to an SVG

Each per-region PNG is converted to an SVG outline using the [Potrace](http://potrace.sourceforge.net/) algorithm (via the [`potracer` Python package](https://github.com/tatarize/potrace)).
The tracing process works as follows:

1. Thresholds the PNG alpha channel at α = 128 (50% opacity) to create a binary bitmap mask
2. Passes the bitmap to Potrace, which fits a series of lines and Bézier curves to the mask boundary
3. Discards the full-canvas background rectangle that Potrace adds by default
4. Saves the resulting SVG with the appropriate fill color mapping to the given region from the chosen colormap

Three Potrace parameters can be adjusted to tailor tracing quality to your specifications:

| Parameter | Default | Effect |
|-----------|---------|--------|
| `turdsize` | 4 px | Minimum island size to trace; filters out small noise pixels |
| `alphamax` | 1.0 rad | Corner threshold; lower values produce more corners, higher values yield smoother curves |
| `opttolerance` | 0.2 | Curve-fitting tolerance; lower values follow the bitmap boundary more closely |

Colors are assigned from the specified Matplotlib colormap, with one color per unique base-region name (L/R variants share the same hue in our implementation).
If adjacent regions receive similar colors from the chosen colormap, pass `--shuffle_colors` to randomize the color assignment, which can be helpful for identifying regions and determining the ordering in the z-plane for the next step.

## 🗂️ Step 4. Defining the region layering order

Since the rendered vector graphics for each region are separate files, they need to be layered on top of each other in the correct z-order; for example, for a lateral view, regions closer to the surface need to be positioned on top of those deeper in the brain.
This comprises the only manual step in the semi-automated workflow: creating three CSV files that specify the layering order for each region in each view.

A separate CSV is required for the left hemisphere, right hemisphere, and both hemispheres together (the last of which should just be the left + right hemispheres pasted together in one CSV, though the plot order should continue numbering).
Each CSV must contain the following columns:

| Column | Description |
|--------|-------------|
| `region` | Region name matching the SVG filename (e.g. `hippocampus`) |
| `Hemisphere` | `L`, `R`, `V`, `B`, `BL`, or `BR` (see the note below) |
| `seg_index` | Integer assigned to the region in the NIfTI segmentation volume |
| `face` | View name: `medial`, `lateral`, `superior`, or `inferior` |
| `plot_order` | Integer; 1 = drawn first (bottom of the stack), higher values = drawn on top |

> [!IMPORTANT]
> **A note about hemisphere annotation**
> In the above table, 'L' and 'R' correspond to the left and right hemispheres, respectively.
> 'V' indicates the vermis, a midline structure exclusive to the cerebellum.
> 'B' indicates a bilateral midline region, like the periaqueductal gray nucleus in the brainstem; this labeling should be used for a single-hemisphere labeling order CSV.
> 'BL' and 'BR' also indicate bilateral midline regions, but these are used to disambiguate whether the region should be rendered in the left-hemisphere SVG or right-hemisphere SVG, respectively, when both hemispheres are requested.

The composite reference image saved during Step 2 is a convenient guide: regions that appear to sit on top of others in the reference image should receive higher `plot_order` values for that view.
Note that the ordering must be specified separately for each view, since a region that is anterior (and thus visible) in the lateral view may be posterior in the medial view.

These CSV files should be placed in the atlas data directory alongside the `vectors/` subdirectory:

```
# Python package file structure
subcortex_visualization/
  data/
    My_Atlas/
      - My_Atlas_both_ordering.csv
      - My_Atlas_L_ordering.csv
      - My_Atlas_R_ordering.csv
      vectors/
        - RegionA_L_lateral.svg
        - RegionA_L_medial.svg
        - RegionA_L_superior.svg
        - RegionA_L_inferior.svg
        - RegionA_R_lateral.svg
        - RegionA_R_medial.svg
        - RegionA_R_superior.svg
        - RegionA_R_inferior.svg

# R package file structure
subcortexVisualizationR/
  inst/
    extdata/
      data/
        My_Atlas/
          - My_Atlas_both_ordering.csv
          - My_Atlas_L_ordering.csv
          - My_Atlas_R_ordering.csv
          vectors/
            - RegionA_L_lateral.svg
            ...
```

To get a sense of what these files look like with an atlas we've already implemented, here are the three region layering order CSVs for the Melbourne Subcortex Atlas (S1 resolution):

* [Melbourne_S1_L_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_L_ordering.csv)
* [Melbourne_S1_R_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_R_ordering.csv)
* [Melbourne_S1_both_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_both_ordering.csv)


## Running the full pipeline

A ready-to-run shell script is provided at [`adding_new_atlases/semi_automated_pipeline_code/call_automate_create_meshes_and_SVGs.sh`](call_automate_create_meshes_and_SVGs.sh).
Edit the variables at the top to point to your atlas files, then run it from the `semi_automated_pipeline_code/` directory:

```bash
repository_path=/path/to/cloned/subcortex_visualization/
cd $repository_path/adding_new_atlases/semi_automated_pipeline_code

# Set the name of the new atlas you want to process
atlas_name=name_of_new_atlas

# Paths derived from the atlas name
atlas_data_path=${repository_path}/atlas_info/original_space/${atlas_name}
atlas_SVG_output_path=${repository_path}/subcortex_visualization/data/${atlas_name}

# Mesh smoothing parameters, feel free to change these as suits your atlas
smooth_i=20   # Number of Laplacian smoothing iterations
smooth_f=0.7  # Smoothing factor per iteration (0–1)
cmap=viridis  # Matplotlib colormap for region colors

# Input file paths
atlas_nii=${atlas_data_path}/${atlas_name}.nii.gz
atlas_lookup_txt=${atlas_data_path}/${atlas_name}_lookup.txt

# Run the pipeline
python automate_create_meshes_and_SVGs.py \
    --atlas_name             ${atlas_name} \
    --atlas_nii              ${atlas_nii} \
    --atlas_lookup_txt       ${atlas_lookup_txt} \
    --atlas_output_data_path ${atlas_SVG_output_path} \
    --smooth_i               ${smooth_i} \
    --smooth_f               ${smooth_f} \
    --cmap                   ${cmap}
```

Additional optional flags:

| Flag | Effect |
|------|--------|
| `--exclude_list region1 region2 ...` | Skip specific regions when building meshes (in YABplot) |
| `--overwrite_meshes` | Rebuild `.vtk` mesh files even if they already exist |
| `--shuffle_colors` | Randomise color assignment to improve contrast between adjacent regions |
| `--zoom <float>` | Adjust camera zoom for rendering (default: 2.5) |

Once the script completes, create the three region-ordering CSV files (Step 4 above), then reinstall the package as described in [Re-installing the package with the new atlas](#re-installing-the-package-with-the-new-atlas).

## Re-installing the package with the new atlas

Woohoo, you made it! 🥇
Now you just need to reinstall the Python and/or R package once you've added your new vector graphics and lookup tables. 
That can be accomplished by simply navigating to the base level of this repository and running the following for Python:

```bash 
# Change to where you've cloned this repo
cd /path/to/github/subcortex_visualization 

# To reinstall the subcortex-visualization package
python3 -m pip install . 
```

And for R, run from R (in either the terminal or Rstudio):

```R 
# Change to where you've cloned this repo
setwd("/path/to/github/subcortex_visualization/subcortexVisualizationR")

# To reinstall the subcortexVisualizationR package
remotes::install_local(".")
```
