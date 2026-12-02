from setuptools import setup, find_packages

setup(
    name='subcortex_visualization',
    version='1.3.4',
    python_requires='>=3.11',
    description='Visualize subcortical brain data from SVG templates',
    author='Annie G. Bryant',
    packages=find_packages(),
    include_package_data=True,  # ← IMPORTANT
    package_data={
        'subcortex_visualization': ['data/*/*.svg', 'data/*/vectors/*', 'data/*/*.csv', 'atlases/*/*/*.nii.gz', 'atlases/*/*/*.csv'],
    },
)
