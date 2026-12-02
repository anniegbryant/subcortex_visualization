# DIY: Custom vectorized atlases for a given segmentation

<img src="../../docs-site/docs/images/custom_vector_method.png" width="60%">

While this package comes with [sixteen subcortical and cerebellar atlases](https://anniegbryant.github.io/subcortex_visualization/atlas_info/), you can add any new segmentation (cortical or non-cortical) through three-dimensional (3D) mesh rendering and manual tracing.
This walkthrough will help you through the two key steps for this custom segmentation pipeline:

1. Rendering a series of surface meshes from your parcellation atlas (starting from a .nii.gz volume), using the [`surfice_atlas`](https://github.com/neurolabusc/surfice_atlas) visualization software developed by the lab of [Professor Chris Rorden](https://github.com/neurolabusc) (see [Rorden 2025, *Nature Methods*](https://www.nature.com/articles/s41592-025-02764-6)); and 
2. Tracing the outline of each region in the rendered mesh in vector graphic editing software (we use [Inkscape](https://inkscape.org/) in the tutorial as a powerful and free option), to yield a two-dimensional image of your atlas in scalable vector graphic (.svg) format.

If you use a particular segmentation atlas in your research and would like to visualize data in that atlas in two dimensions, you can follow along with this guide.
We used this manual pipeline for the Brainstem Navigator atlas, for which the large number of small, closely-packed nuclei made automated tracing impractical.

> [!TIP]
> **Looking for a faster option?** For most atlases, we'd recommend starting with the **[semi-automated pipeline](../semi_automated_pipeline_code/)**, which renders per-region surface meshes with [yabplot](https://github.com/teanijarv/yabplot) and automatically traces them into SVGs with the [Potrace](http://potrace.sourceforge.net/) algorithm (via [`call_automate_create_meshes_and_SVGs.sh`](../semi_automated_pipeline_code/call_automate_create_meshes_and_SVGs.sh) and [`automate_create_meshes_and_SVGs.py`](../semi_automated_pipeline_code/automate_create_meshes_and_SVGs.py)).
> You can always touch up specific regions by hand in Inkscape afterwards, using the steps in this guide.
> See the [custom segmentation page](https://anniegbryant.github.io/subcortex_visualization/custom_segmentation/) on the project website for a full walkthrough of both pipelines.

## 🧠 Step 1. Creating and visualizing a custom triangulated mesh from a volumetric segmentation/parcellation

First, you'll want to convert from your 3D segmentation atlas (stored as a NIFTI image) to a triangulated mesh rendering.
There are some very helpful existing resources out there on this step:  

* Madan (2015) provides a comprehensive tutorial for constructing 3D surface meshes from a volumetric atlas using a combination of ITK-SNAP and ParaView programs, which are helpful for users who prefer a graphical user interface (GUI)-based approach 
* The [NiiVue package](https://niivue.com/demos/features/meshes.html) offers excellent resources for web-based surface mesh rendering; for example, the SUIT probabilistic cerebellar lobule atlas is rendered as a mesh with interactive viewing options at [https://niivue.com/demos/features/mesh.atlas.suit.html](https://niivue.com/demos/features/mesh.atlas.suit.html)

For users who prefer a **programmatic Python-based approach**, we will walk through a solution developed by the [lab of Professor Chris Rorden](https://github.com/rordenlab/) that makes use of two of their Python scripts:  

1. [niiAtlas2mesh.py](https://github.com/rordenlab/pythonScripts/blob/main/atlas2mz3/niiAtlas2mesh.py)
2. [combinemz3.py](https://github.com/rordenlab/pythonScripts/blob/main/atlas2mz3/combinemz3.py)

This method will generate one color-coded 3D mesh file (`.mz3`) for your segmentation, which can then be rendered interactively in the [`Surf Ice`](https://github.com/neurolabusc/surf-ice) GUI software (described in more detail in [Rorden *Nature Methods*, 2025](https://www.nature.com/articles/s41592-025-02764-6)).

### Generating the .mz3 file in Python

We provide a straightforward python script, [`volume_to_mesh_mz3.py`](volume_to_mesh_mz3.py), that allows you to pass in your segmentation volume (in NIfTI format) and generates the `.mz3` color-coded 3D surface mesh. 
It can be run as follows, with the Melbourne Subcortex Atlas (S1 resolution; 8 regions per hemisphere) as an example:

```Python
python volume_to_mesh_mz3.py \
    --input_volume Melbourne_S1.nii.gz \
    --output_path mesh_outputs/ --out_file Melbourne_S1.mz3 \
    --index_max 8 --colors plasma_8_colors.txt --delete_mz3
```

Where: 

* `input_volume` is your volumetric segmentation (here, we use the S1 resolution from the Melbourne Subcortical Atlas as an example; see [Tian et al. *Nature Neuroscience*, 2020](https://www.nature.com/articles/s41593-020-00711-6))
* `output_path` (optional) is a working directory where individual `.mz3` files can be saved per region; these can be deleted.
* `out_file` (optional) is the name for your final generated `.mz3` file. 
* `index_max` (optional) is the maximum segmentation index you want to use; for example, if you have eight regions per hemisphere, setting this to 8 means the mesh will only be for one hemisphere (Right hemisphere in this case). You can also set an `index_min` for the same purpose.
* `colors` (optional) is an RGBA color lookup table for custom control over the mesh colors. 
* `delete_mz3` is an optional flag to delete intermediate `.mz3` files that were generated for each region in `output_path`.

The default color scheme comes from [`colors.txt`](https://github.com/rordenlab/pythonScripts/blob/main/atlas2mz3/colors.txt), but it's very straightforward to make your own custom colormap. 
Any colormap can be used, and the number of discrete colors to sample should be set to match the number of subregions in the given atlas and number of hemispheres---for example, for the left subcortex in the Melbourne S2 atlas, 16 colors should be sampled.
Here's how to select 8 evenly-spaced shades across the `plasma` colormap from `Matplotlib`, which we used for the Melbourne S1 right-hemisphere surface example:

```Python
import numpy as np
import matplotlib

cmap = matplotlib.colormaps.get_cmap('plasma') # Use plasma colormap
colors = cmap(np.linspace(0, 1, 8)) # Sample 8 colors
rgb_colors = colors[:, :3] # Extract RGB (no alpha)
rgb_256 = (rgb_colors * 256).astype(int) # 0-256 scaling
np.savetxt('my_colors.txt', rgb_256, fmt='%d') # Save colors to .txt file
```

Alternatively, [`generate_color_map.py`](generate_color_map.py) does this for you from the command line (e.g., `python generate_color_map.py --num_colors 8 --cmap_name plasma --output_file plasma_8_colors.txt`).

Generally speaking, we recommend separating out the two hemispheres for maximum visibility along the medial face (i.e., so medial areas are not obstructed by the opposite hemisphere).
If there are substantial structural differences between the left and right hemispheres, this process should be repeated separately for each hemisphere; otherwise, the traced regions can simply be mirrored along the horizontal axis, though one should still use the appropriate region name suffixes as discussed below.

#### Alternative scenario: all regions in separate NIfTI files

While some atlases are provided as a single NIfTI file, where each voxel is assigned an integer value corresponding to its region index, others are distributed with individual NIfTI files for each region.
For example, in the [Brainstem Navigator](https://www.nitrc.org/projects/brainstemnavig) atlas by [Bianciardi and colleagues (2015)](https://pmc.ncbi.nlm.nih.gov/articles/PMC4684653/), the 66 regions between the two hemispheres (including midline structures) are distributed as separate NIfTI files.

For such cases, we provide an alternative Python script, [`individual_volumes_to_mesh_mz3.py`](individual_volumes_to_mesh_mz3.py), that works the same way as [`volume_to_mesh_mz3.py`](volume_to_mesh_mz3.py) but constructs each region mesh from a separate NIfTI rather than from one composite volume.
The syntax would be as follows, for the right hemisphere only (using the Brainstem Navigator atlas as an example, which should be downloaded first):

```bash
# Generate viridis colormap for 37 nuclei
python generate_color_map.py --num_colors 37 --cmap_name viridis --output_file viridis_37.txt

# Single-hemisphere; change the path to where you downloaded the Brainstem Navigator atlas
python individual_volumes_to_mesh_mz3.py \
    --input_dir /path/to/downloaded/Brainstem_Navigator_v1.0/2a.BrainstemNucleiAtlas_MNI/labels_thresholded_binary_0.35_RH \
    --output_path mesh_outputs/ --out_file Brainstem_Navigator.mz3 \
    --colors viridis_37.txt --delete_mz3
```

The full set of calls we used for the Brainstem Navigator atlas is in [`call_Brainstem_Navigator_mesh_creation.sh`](call_Brainstem_Navigator_mesh_creation.sh).

### Visualizing the 3D mesh

Once you have your combined 3D mesh in `.mz3` format (in our example, that's `Melbourne_S1.mz3`), you can visualize this using the [`Surf Ice`](https://github.com/neurolabusc/surf-ice) GUI software.

Boot up Surf Ice and open the `Melbourne_S1.mz3` file (using File > Open to select Melbourne_S1.mz3), and you should have a color-coded three-dimensional mesh rendered on your screen.

<img src="../../docs-site/docs/images/surfice_example.gif" width="70%">

If you use this method, we recommend rotating the object until you reach the desired angle(s) for generating your two-dimensional atlas, then taking a screenshot from the medial, lateral, superior, and inferior perspectives.


## 🎨 Step 2. Tracing the outline of each region in vector graphic editing software

### Creating outlines for each region

Next, pour yourself a big mug of coffee to sit and trace the outline of each region in [Inkscape](https://inkscape.org/) (or a similar vector graphic editing program) ☕️
We'll walk you through the steps using Inkscape.

Open up a new image (.svg) in Inkscape, and import the PNG snapshot generated from the above rendered mesh by either clicking `⌘+I` (Mac) or `Ctrl+I` (Windows), or `File > Import`.
We'll use the 'Freehand lines' tool for tracing, which looks like the following along your toolbar:

<img src="../../docs-site/docs/images/inkscape_freehand_lines.png" width="50%">

And then go ahead and trace your first region in your image!
We recommend setting 'Smoothing' in your top toolbar to around 20-25 (we use 25.0 in this example), which means that you can do a pretty quick first pass at tracing each region and the path won't stick to every bump you draw.

<img src="../../docs-site/docs/images/tracing_example.gif" width="70%">

Once you finish your first trace, if you want to edit any of the points in the path, just double-click on the black line and you can click and drag the points to adjust their spacing.
Rinse and repeat: go ahead and trace the outline for all of the regions in your atlas.
Once you finish, when you take away the 3D mesh PNG underneath, you should have a set of outlines that resemble a minimalist aesthetic line-art tattoo, like so:

<img src="../../docs-site/docs/images/trace_outline_combined.png" width="50%">

### Labeling each region in the SVG metadata

After you finish tracing the outline for each region, you can store the name of that region along with the face (medial, lateral, superior, or inferior) and hemisphere (right or left) to identify that region programmatically in Python/R.
In Inkscape, you can accomplish this by selecting a given region (here, the right putamen shown on the lateral face).
In the 'Object Properties' pane shown on the right, in the 'Title' text box, you should then put the name of the region (e.g., 'putamen'), face (e.g., 'lateral'), and hemisphere (e.g., 'R'), all as one string separated by underscores, as shown in the screenshot.
In other words, for the highlighted region, its title should be 'putamen_lateral_R':

<img src="../../docs-site/docs/images/inkscape_region_naming_demo.png" width="80%">

Once you add the title to each region, congrats, you've finished creating the vector graphic for the given hemisphere for your custom atlas!

### Repeating for the other hemisphere and views

You may notice that the above SVG image is saved as 'Melbourne_S1_R.svg', which indicates that this file corresponds to the Melbourne Subcortex Atlas at granularity level S1 in the Right hemisphere (R).
For the package, each view is saved as its own file (e.g., 'Melbourne_S1_R_lateral.svg'), as described in the next section.

If your atlas is left-right symmetric, you can just copy-paste the SVG objects into a new file for the left hemisphere (e.g., 'Melbourne_S1_L_lateral.svg'), making sure you flip the image along the $y$-axis (i.e., left-right mirror) and update each region's Title to end with '_L' rather than '_R'.

Repeat the tracing for each view you want to support (medial, lateral, superior, and inferior for the atlases included in this package), saving one SVG per hemisphere and view.

### Saving your traced SVGs

The package draws your traced SVGs directly: for each hemisphere and view, it reads the matching file and colors each region's outline by looking up its Title, layering regions according to the lookup tables described below.
So, all you need is one SVG per hemisphere and view, named `{atlas}_{hemisphere}_{view}.svg` (e.g., `My_Atlas_R_lateral.svg`), where:

* `{atlas}` is the name you'll pass as `atlas=` when plotting (and the name of the atlas folder described below);
* `{hemisphere}` is 'L' or 'R'; and
* `{view}` is 'medial', 'lateral', 'superior', or 'inferior'.

Every region in a file should have a Title in the format `{region}_{view}_{hemisphere}` (e.g., 'putamen_lateral_R').
Bilateral midline regions (see the hemisphere note in the lookup table section below) should use 'B' as their hemisphere in every file (e.g., 'PAG_superior_B').

For the superior and inferior views, you can optionally add a combined image of both hemispheres traced together, named `{atlas}_both_{view}.svg` (e.g., `My_Atlas_both_superior.svg`), with each region titled the same way.
When you plot both hemispheres, this combined image is drawn as a single panel; without it, the left and right hemisphere images are drawn as separate panels.
Here's what a combined both-hemisphere image looks like in Inkscape for the Melbourne S1 atlas:

<img src="../../docs-site/docs/images/Melbourne_S1_both_inkscape.png" width="80%">

> [!IMPORTANT]
> The package reads the raw path coordinates and does not apply SVG `transform` attributes.
> Before saving, apply or remove any transforms (for example, those left over from mirroring the left hemisphere or from Inkscape layers/groups), e.g. with `Path > Object to Path` and Inkscape's 'Store transformation: Optimized' preference.
> Otherwise, some regions may appear shifted or mirrored when plotted.

## 🗂️ Organizing the file structure correctly for your custom atlas

Once you have one SVG per hemisphere and view, create a folder named after your atlas and copy the SVGs into it.
Put that folder in `subcortex_visualization/data/` (for the Python package) and in `subcortexVisualizationR/inst/extdata/data/` (for the R package), with the following structure:

```bash
# Python package file structure
subcortex_visualization/
    data/
        My_Atlas/
            - My_Atlas_L_lateral.svg
            - My_Atlas_L_medial.svg
            - My_Atlas_L_superior.svg
            - My_Atlas_L_inferior.svg
            - My_Atlas_R_lateral.svg
            - My_Atlas_R_medial.svg
            - My_Atlas_R_superior.svg
            - My_Atlas_R_inferior.svg
            - My_Atlas_both_superior.svg   # optional
            - My_Atlas_both_inferior.svg   # optional

# R package file structure
subcortexVisualizationR/
    inst/
        extdata/
            data/
                My_Atlas/
                    - My_Atlas_L_lateral.svg
                    ...
```

The package recognizes this layout automatically from the file names, so there's nothing else to configure.
(Atlases created with the [semi-automated pipeline](../semi_automated_pipeline_code/) instead store one SVG per region in a `vectors/` subfolder, e.g. `My_Atlas/vectors/putamen_R_lateral.svg`; if an atlas folder contains a `vectors/` subfolder, that layout is used.)


### 🔎 Lookup tables to indicate the order for drawing regions

Home stretch, you're almost done 🏃‍♀️

The last step to get plotting with your custom atlas is to create lookup tables that specify which regions to draw in each view and in what order (e.g., in a lateral view, regions closer to the surface should be drawn on top of deeper ones).
A separate CSV is required for the left hemisphere, right hemisphere, and both hemispheres together (the last of which should just be the left + right hemisphere tables pasted together in one CSV, with `plot_order` continuing to count upward).
Each table, in .csv format, should have the following five columns:  

1. `region`: Name of the region (e.g., 'accumbens')
2. `Hemisphere`: Which hemisphere the corresponding region belongs to: 'L' for left or 'R' for right (see the note below for midline regions).
3. `seg_index`: Integer assigned to the corresponding region in the NIfTI segmentation volume
4. `face`: Which face to plot: 'medial', 'lateral', 'superior', or 'inferior'
5. `plot_order`: In which order should this region be plotted? A value of 1 means this region will be drawn first (i.e., on the bottom) and higher values mean the region will be drawn higher in the stack (i.e., closer to the top). This is only relevant if some regions are overlapping and you care about plotting order.

Note that the ordering must be specified separately for each view, since a region that is visible on top in the lateral view may be hidden underneath in the medial view.

> [!NOTE]
> **A note about hemisphere annotation:** besides 'L' and 'R', the `Hemisphere` column also accepts codes for midline structures.
> 'V' indicates the vermis, a midline structure exclusive to the cerebellum.
> 'B' indicates a bilateral midline region, like the periaqueductal gray nucleus in the brainstem; this labeling should be used in a single-hemisphere lookup table.
> 'BL' and 'BR' also indicate bilateral midline regions, but are used in the both-hemisphere table to say whether the region should be drawn with the left or the right hemisphere.

Take a look at the example lookup tables provided for the Melbourne Subcortex Atlas S1 segmentation in the left hemisphere, right hemisphere, and both hemispheres to see exactly how these files are organized.
In the case of the Melbourne Subcortex Atlas S1 subcortical atlas, this corresponds to three lookup table files (linked to the actual files for this atlas for reference):

* [Melbourne_S1_L_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_L_ordering.csv)
* [Melbourne_S1_R_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_R_ordering.csv)
* [Melbourne_S1_both_ordering.csv](https://github.com/anniegbryant/subcortex_visualization/blob/main/subcortex_visualization/data/Melbourne_S1/Melbourne_S1_both_ordering.csv)

Adding those lookup tables to your data directory should yield the final file structure for your new atlas:

```bash
# Python package file structure
subcortex_visualization/
    data/
        My_Atlas/
            - My_Atlas_both_ordering.csv
            - My_Atlas_L_ordering.csv
            - My_Atlas_R_ordering.csv
            - My_Atlas_L_lateral.svg
            - My_Atlas_L_medial.svg
            ...

# R package file structure
subcortexVisualizationR/
    inst/
        extdata/
            data/
                My_Atlas/
                    - My_Atlas_both_ordering.csv
                    - My_Atlas_L_ordering.csv
                    - My_Atlas_R_ordering.csv
                    - My_Atlas_L_lateral.svg
                    ...
```

## Re-installing the package with the new atlas

And with that, you'll just need to reinstall the Python and/or R package once you've added your new vector graphics and lookup tables! 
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
