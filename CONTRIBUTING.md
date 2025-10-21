# Prerequisites

* A Bash shell environment (v4.0+).
* Standard GNU core utilities (e.g., `find`, `awk`, `sed`, `sort`).
* A Linux/Gnome system is required to test the wallpapers locally.

# Adding New Wallpapers

## Overview

The aim of the project is to port the cool and good .heic wallpapers that were made for MacOS, and to make the usable in a linux system.

Right now the best source for such .heic Dynamic Wallpaper is [https://dynamicwallpaper.club/](dynamicwallpaper.club).

## Steps

### Get the Dynamic Wallpaper

* Browse [https://dynamicwallpaper.club/gallery](dynamicwallpaper.club) and look for some good wallpapers that are not currently present in the repo, and download the .heic files of them.

### Extract wallpapers from the .heic file

1.  **Extract:** Use a service like [https://heic.online/](https://heic.online/) to extract the `.jpeg` (or `.png`) files from the downloaded `.heic`.
2.  **Choose Theme Name:** Decide on a name for your theme (e.g., "Catalina" or "Big Sur").
3.  **Create Directory:** Create a new directory named after your theme to store the images (e.g., `mkdir catalina`).
4.  **Sort and Rename:**
    * Arrange the extracted images in chronological order. The first image must correspond to 12:00 AM (midnight).
    * Rename the files using a **zero-padded numerical prefix** to ensure correct sorting. Place them inside the directory you created.

    **Example file structure:**

    ```
    catalina/
    ├── catalina-01.png
    ├── catalina-02.png
    ├── catalina-03.png
    ...
    └── catalina-12.png
    ```

### 3. Generate the XML Files

This repository includes a Bash script (`./generate_xml.sh`) to automate the creation of the necessary XML files.

1.  **Make Executable (if needed):**
    ```bash
    chmod +x ./generate_xml.sh
    ```

2.  **Run the Script:**
    Use the `--type=all` command to generate both files (`<THEME>-timed.xml` and `<THEME>.xml`) automatically.

    ```bash
    # Usage:
    # ./scripts/generate_xml.sh --type=all "Theme Name" <path-to-your-image-dir> [transition-duration]
    
    # Example:
    ./generate_xml.sh --type=all "Catalina" ./catalina
    ```

    This will create `Catalina-timed.xml` and `Catalina.xml` in your current directory.

* The script automatically calculates the static durations to fill a 24-hour cycle.
* You can optionally specify a transition duration (in seconds) as the final argument. The default is `5.0`.

> [!IMPORTANT]
> **Important Note:** The generated XML files will contain a `__LOCATION__` placeholder. **Do not modify this placeholder.** It is used by the repository's installation system to set the correct paths.

