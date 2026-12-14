# Upload to GitHub

Target: [https://github.com/ASA-BIOP-COMPASS/ST1_4_TITE-mISO_design](https://github.com/ASA-BIOP-COMPASS/ST1_4_TITE-mISO_design). The repository is already created. Review the research-release draft and license before uploading to the public repository.

1. Unzip the archive. Open the `ST1_4_TITE-mISO_design` folder. On macOS use Command+Shift+. to display hidden files.
2. In the empty GitHub repository click **uploading an existing file**. Drag the contents inside the folder, not the ZIP or an extra enclosing folder. Preserve directories. Commit to `main` if allowed by organization rules.
3. Confirm `README.md`, `index.html`, `R/`, `.github/workflows/r-check.yml`, and `.nojekyll` are at the expected paths. Browser upload can omit dotfiles; use Terminal if needed.
4. Open Actions → R smoke tests. Check actual workflow status. Run the full simulations locally and examine reference differences.
5. Enable Pages as described in [GitHub Pages guide](github_pages_website_guide.md).

## Terminal alternative for an empty remote

```bash
cd ~/Downloads/ST1_4_TITE-mISO_design
git init
git add .
git status
git commit -m "Initialize TITE-mISO design research repository"
git branch -M main
git remote add origin https://github.com/ASA-BIOP-COMPASS/ST1_4_TITE-mISO_design.git
git push -u origin main
```

Authenticate with your authorized GitHub account. If the remote already has commits, clone it and copy the reviewed files into the clone instead; do not force push. Organization workflow permissions may be required.

Suggested description: Time-to-event modified isotonic regression-based phase I/II dose optimization (published as mISO-B): reproducible R simulations, scientific documentation, and AI agent skill.
