# Necessary imports 
import pandas as pd
import numpy as np

# Files 
from importlib.resources import files

def get_atlas_regions(atlas_name):
    """
    Return the names of regions in a given subcortical or cerebellar atlas.

    Parameters
    ----------
    atlas_name : str
        Name of the subcortical/cerebellar atlas.

    Returns
    -------
    np.ndarray or tuple of np.ndarray
        For most atlases: a 1-D array of region names ordered by segmentation index.
        For 'SUIT_cerebellar_lobule': a tuple of (hemisphere_regions, vermis_regions).
        For atlases with midline regions (Hemisphere 'B' in the ordering file, e.g. 'Brainstem_Navigator'):
        a tuple of (hemisphere_regions, midline_regions).
    """

    # If the atlas is the SUIT cerebellar lobules, use hemisphere of 'both'
    if atlas_name == 'SUIT_cerebellar_lobule':
        hemisphere = 'both'

        # Load ordering file
        atlas_ordering = pd.read_csv(files("subcortex_visualization").joinpath(f"data/{atlas_name}/{atlas_name}_{hemisphere}_ordering.csv"))

        # Identify regions for left/right cerebellar hemispheres versus vermis
        hemisphere_regions = np.asarray(atlas_ordering.query("Hemisphere == 'L'").sort_values('seg_index').region.unique())
        vermis_regions = np.asarray(atlas_ordering.query("Hemisphere=='V'").sort_values('seg_index').region.unique())

        # Return both lists of regions as a tuple
        return (hemisphere_regions, vermis_regions)

    # Load the left-hemisphere ordering file just to get names
    atlas_ordering = pd.read_csv(files("subcortex_visualization").joinpath(f"data/{atlas_name}/{atlas_name}_L_ordering.csv"))

    # If some regions are midline ('B', e.g. Brainstem_Navigator) and some are 'L' or 'R', return both sets
    if (atlas_ordering['Hemisphere'] == 'B').any():
        # Sort by segmentation index and print the array of region names
        hemisphere_regions = np.asarray(atlas_ordering.query("Hemisphere=='L'").sort_values('seg_index').region.unique())
        midline_regions = np.asarray(atlas_ordering.query("Hemisphere=='B'").sort_values('seg_index').region.unique())

        # Return both lists of regions as a tuple
        return (hemisphere_regions, midline_regions)

    # Else, sort by segmentation index and return the array of region names
    unique_regions = np.asarray(atlas_ordering.sort_values('seg_index').region.unique())

    return unique_regions
