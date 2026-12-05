# Linux Lab Scripts

Bash scripts and notes for the laboratory works in the "System Programming and Operating System Administration" course.

## Lab6

### Description

GitHub Actions workflow for building `count-files` RPM and DEB packages. The workflow is described in `.github/workflows/build-packages.yml` and runs on push and pull request to `main`, on tags `v*` and manually (`workflow_dispatch`).

```
Test script -> RPM (fedora, almalinux:9) | DEB (ubuntu:22.04, ubuntu:24.04, debian:12) -> GitHub Release
```

Files:
- `.github/workflows/build-packages.yml` - workflow
- `count_files.sh`, `count-files.conf` - script and config in the repository root
- `packaging/rpm/count-files.spec` - spec file from Lab4
- `packaging/deb/debian/` - `debian/` directory from Lab5

Changes compared to the lab instructions:
- `count-files.conf` is copied to the DEB build directory - `debian/rules` from Lab5 installs it, without it the build fails (`install: cannot stat 'count-files.conf'`)
- in the spec file `count_files_homework.sh` is replaced with `count_files.sh` - the workflow puts `count_files.sh` into `count-files-1.0.tar.gz`
- RPM packages are copied to `dist/` before upload - in a container `~` points to the container home, so `~/rpmbuild/...` may not be found by `upload-artifact`
- `debian/` files are copied from `lab_5/count-files-1.0/debian/` instead of `~/deb-build/count-files-1.0/debian/`
- only the needed files are added to the commit instead of `git add .`
<img width="1920" height="858" alt="build" src="https://github.com/user-attachments/assets/16e4eae4-3425-4a2a-9ea6-d9ec6e60f877" />


### Usage

Run the workflow: push to `main` or **Actions -> Build Packages -> Run workflow**

Download packages: **Actions -> run -> Summary -> Artifacts**

Create a release:
```
git tag v1.0.0
git push origin v1.0.0
```

Packages are attached to the release: **Releases -> v1.0.0 -> Assets**

### Script testing job

- job `Test script` runs before the builds, build jobs have `needs: test`
- `bash -n` - syntax check
- `shellcheck -S error` - static analysis, the workflow stops only on errors
- test run of the script with input `.sh`, the output must contain a number
- every built package is also installed, `count_files` is run and the package is removed
<img width="1901" height="800" alt="test" src="https://github.com/user-attachments/assets/b656d020-b7ab-4e90-9d9a-1e2024ca3bae" />


### Releases with packages

- trigger `tags: [ 'v*' ]`
- job `GitHub Release` runs only for tags (`if: startsWith(github.ref, 'refs/tags/v')`) after all builds
- `actions/download-artifact` collects all artifacts into one directory (`merge-multiple: true`)
- `softprops/action-gh-release` creates the release, attaches the packages and generates release notes
- `permissions: contents: write` only for this job, the rest of the workflow has `contents: read`
<img width="1917" height="749" alt="release" src="https://github.com/user-attachments/assets/fbc2b1da-521f-44ff-94f4-95d2ba236adf" />


### Build matrix

- RPM: `fedora:latest`, `almalinux:9` -> `count-files-1.0-1.fc45.noarch.rpm`, `count-files-1.0-1.el9.noarch.rpm`
- DEB: `ubuntu:22.04`, `ubuntu:24.04`, `debian:12`
- DEB packages get a distribution suffix (`count-files_1.1+ppa1_ubuntu22.04_all.deb`), so files do not overwrite each other in the release
- `fail-fast: false` - a failed build on one distribution does not stop the others
- unique artifact names: `rpm-fedora`, `rpm-el9`, `deb-ubuntu22.04`, `deb-ubuntu24.04`, `deb-debian12`
- `rpmdev-setuptree` is replaced with `mkdir -p ~/rpmbuild/{...}` - `rpmdevtools` is not needed
<img width="1920" height="860" alt="matrix" src="https://github.com/user-attachments/assets/801a6cc2-9e18-4c6f-b191-63c649963916" />


### Dependency caching

- `actions/cache` keeps downloaded packages between runs
- cache key: distribution + hash of `count-files.spec` or `debian/control`, a new cache is created when dependencies change
- APT: `/etc/apt/apt.conf.d/docker-clean` is removed, so `.deb` files stay in `/var/cache/apt/archives`
- DNF: `--setopt=keepcache=True`, cached directories `/var/cache/dnf` (dnf4) and `/var/cache/libdnf5` (dnf5)
- `tar` is installed first in RPM containers, `actions/cache` needs it
- `devscripts` removed and `--no-install-recommends` added for DEB builds
- second run: 88 MB of apt packages restored from cache in 1 s
<img width="1920" height="747" alt="cache" src="https://github.com/user-attachments/assets/db6c3930-5ae6-43eb-ba3e-7cd1a8adc64d" />


## Lab5

### Description
DEB package count-files for Debian-based distributions (Ubuntu, Debian, Linux Mint). The package installs the count_files.sh script as the count_files command. Built with debhelper (compat 13) on Ubuntu 22.04.

Package files:
1. count_files.sh - the script
2. count-files.conf - configuration file
3. debian/control - package metadata and dependencies
4. debian/changelog - version history
5. debian/rules - build rules, installs the script and the config
6. debian/postinst, debian/prerm - maintainer scripts
7. debian/copyright, debian/source/format - license and source format (3.0 (native))

Changes compared to the lab instructions:
1. debian/install is not used. Its second field is a target directory, not a new file name, so count_files.sh usr/bin/count_files conflicts with the file already installed by override_dh_auto_install (dh_install: error: mkdir debian/count-files/usr/bin/count_files: File exists). The script is installed only by debian/rules
2. example files created by dh_make (*.ex, README.*, *.docs) are removed
3. Standards-Version: 4.6.0 - the version generated by dh_make on Ubuntu 22.04
4. date in debian/changelog uses the RFC 2822 format (+0200 instead of GMT)
5. for the PPA upload the version is 1.1+ppa1 and the distribution is jammy: a native package must not have a Debian revision (-1), 1.1~ppa1 would be lower than 1.1-1, and Launchpad accepts only Ubuntu series names
<img width="1124" height="447" alt="run" src="https://github.com/user-attachments/assets/3a60a735-0281-4df6-a0c8-4085554c5989" />

### Usage
Build:
```bash
sudo apt install build-essential debhelper dh-make
cd count-files-1.0
dpkg-buildpackage -us -uc -b
```

Inspect, install, run, remove:
```bash
dpkg -I ../count-files_1.1-1_all.deb
dpkg -c ../count-files_1.1-1_all.deb
sudo dpkg -i ../count-files_1.1-1_all.deb
count_files
sudo apt remove count-files
```

Install from the PPA:
```bash
sudo add-apt-repository ppa:zlata-launchpad-username16543/count-files
sudo apt update
sudo apt install count-files
```

### Configuration files
1. count-files.conf is installed to /etc/count-files/count-files.conf (mode 644) by debian/rules
2. the script reads TARGET_DIR from the config, default is /etc
3. dh_installdeb marks files in /etc as conffiles automatically: user changes are kept on upgrade
4. apt remove keeps the config (package state rc), apt purge deletes it
<img width="1330" height="641" alt="config-remove-purge" src="https://github.com/user-attachments/assets/674eb0f4-6142-4c69-93c9-7f1892b2bffc" />

### postinst and prerm scripts
1. debian/postinst - runs on configure, prints the config path and the command name
2. debian/prerm - runs on remove, upgrade, deconfigure, prints a removal message
3. both scripts use set -e and contain the #DEBHELPER# token
4. version raised to 1.1-1, dpkg -I shows conffiles, postinst and prerm in the control archive
<img width="1329" height="463" alt="postinst" src="https://github.com/user-attachments/assets/73fe9a86-c33a-46d5-95c9-08fcb4a54c53" />

### PPA on Launchpad
1. Launchpad account, GPG key rsa4096 uploaded to keyserver.ubuntu.com and confirmed in Launchpad
2. PPA ppa:zlata-launchpad-username16543/count-files
3. signed source package: dpkg-buildpackage -S -sa -k<fingerprint>
4. upload: dput ppa:zlata-launchpad-username16543/count-files ../count-files_1.1+ppa1_source.changes
5. Launchpad accepted the upload and built the binary package on its servers (amd64, jammy)
6. the package installs from the PPA with apt install count-files, apt policy shows ppa.launchpadcontent.net as the source
<img width="1280" height="718" alt="image" src="https://github.com/user-attachments/assets/868875d9-8d84-44d9-8571-146adad39e11" />

### RPM vs DEB
| | DEB | RPM |
|---|---|---|
| Package description | `debian/` directory, several files | one `.spec` file |
| Metadata | `debian/control` | spec header (`Name`, `Version`, `Summary`) |
| Dependencies | `Depends`, `Build-Depends` | `Requires`, `BuildRequires` |
| Build instructions | `debian/rules` (Makefile + debhelper) | `%prep`, `%build`, `%install` |
| File list | collected automatically from `debian/<package>/` | listed explicitly in `%files` |
| Changelog | `debian/changelog` | `%changelog` in the spec |
| Config files | files in `/etc` become conffiles automatically | marked with `%config(noreplace)` |
| Install scripts | `preinst`, `postinst`, `prerm`, `postrm` files | `%pre`, `%post`, `%preun`, `%postun` sections |
| Script argument | action name (`configure`, `remove`, `upgrade`) | number of installed versions (`0` = removal) |
| Build tool | `dpkg-buildpackage` | `rpmbuild` |
| Template | `dh_make` | `rpmdev-newspec` |
| Linter | `lintian` | `rpmlint` |
| File format | `ar` archive: `debian-binary`, `control.tar.*`, `data.tar.*` | header + `cpio` archive |
| File name | `count-files_1.1-1_all.deb` | `count-files-1.1-1.noarch.rpm` |
| Arch-independent | `Architecture: all` | `BuildArch: noarch` |
| Install / remove | `dpkg -i`, `apt` | `rpm -i`, `dnf` |
| Config removal | `remove` keeps it, `purge` deletes it | no purge, changed config is saved as `.rpmsave` |
| Personal repository | PPA (Launchpad) | COPR (Fedora) |

1. RPM keeps everything in one spec file, so a simple package is described faster, but every installed file has to be listed in %files
2. DEB splits the description into several files and automates more with debhelper: the file list, conffiles and script snippets are generated automatically
3. DEB is stricter about formatting: debian/changelog syntax, tabs in debian/rules, leading spaces in the debian/control description


## Lab 4: RPM package

### Overview
In this lab i packed my Bash script into an RPM package. The package is named `count-files`. After the installation the script works as the command `count_files` from any folder, and it can be updated or removed with the `rpm` tool.
The script shows statistics for a directory: 
- how many regular files, subdirectories and symbolic links it has;
- how many files have the extension the user enters;
- the total size of all files;
- the biggest file with its size and path.

### What is new in version 2.0
- Config file `/etc/count_files.conf`. The variable `DEFAULT_DIR` sets the directory that is checked  when no parameter is given;
- Man page, so `man count_files` shows the full help;
- Option `-h`, which prints a short help;
- Search for the biggest file in the directory;
- Script `%pre`, which makes a backup of the config before an update;
- Script `%post`, which updates the man database and prints a hint after the installation.

### Configuration
```
DEFAULT_DIR=/etc
```
The directory is chosen in this order: the command-line parameter, then `DEFAULT_DIR` from the config, and `/etc` if there isn't config.

### Build
```bash
cd ~/rpmbuild/SOURCES
tar czvf count-files-2.0.tar.gz count-files-2.0
rpmbuild -ba ~/rpmbuild/SPECS/count-files-2.spec
```
The ready package appears in `~/rpmbuild/RPMS/noarch`.
After checking the package, the first command shows the package info and the second one shows the files inside.
<img width="888" height="460" alt="image" src="https://github.com/user-attachments/assets/4f42735a-f861-47dc-9c10-c39813ef964e" />
<img width="883" height="136" alt="image" src="https://github.com/user-attachments/assets/8bceef2a-c8ef-4d20-969d-fdc0d69c707a" />

### Installation and removal
```bash
sudo rpm -ivh --nodeps ~/rpmbuild/RPMS/noarch/count-files-2.0-1*.rpm
sudo rpm -e count-files
```
I use the option `--nodeps` because I work on Lubuntu. It's a Debian-based system, and its packages are managed by `apt` and `dpkg`. The RPM database doesn't know about them. To update an installed package, i use `-Uvh` instead of `-ivh`.

### Usage
After the installation, run the program with the command `count_files`. The program checks the default directory. It is taken from the configuration file `/etc/count_files.conf`. If there is no config, the directory `/etc` is used. Then the program asks for a file extension. Enter it without a dot and after that it prints the statistics (the number of files directories and symbolic links, the number of files with this extension, the total size and the biggest file).
<img width="676" height="261" alt="image" src="https://github.com/user-attachments/assets/05f9a9ef-c429-4205-86de-7ed91c9a1181" />

To check another directory, write its path after the command `count_files /var/log`. If the directory doesn't exist, the program prints an error message and stops. To see a short help, use the option `-h`.

### Manual Page 
The package includes a manual page. To view it, you need to write a command `man count_files`.
<img width="892" height="628" alt="image" src="https://github.com/user-attachments/assets/70638340-f9be-463b-8d69-ea748b09aef6" />
<img width="895" height="634" alt="image" src="https://github.com/user-attachments/assets/e7f83cf0-3caf-43a9-b18e-b463a74f002b" />


## Lab 2-3

### Content

- `count_files_homework.sh` - the script (it's the extended version of the basic /etc file counter);
- `.github/workflows/syntax-check.yml` - GitHub Actions workflow, which checks the script syntax.

### Usage

```bash
./count_files_homework.sh
```
### How it works
It's reading the directory first. The path is taken from the first command-line argument `$1`. If it's empty, the default value `/etc` is used. Then the script checks that the path is an existing directory. If not, it prints an error message. The user types an extension without a dot and it's stored in a variable for later use. The function `count_items` counts the result lines with `wc -l`. `-maxdepth` isn't used because the search is recursive and goes through all nested subdirectories. A separate `find` call with `-name "*.EXTRA"` counts only with the files, which end with the requested extension. `-printf '$s\n'` prints the size of every file in bytes. The sum is shown in bytes and converted to kilobytes.
<img width="778" height="295" alt="image" src="https://github.com/user-attachments/assets/2a600fc2-89fb-46b0-bef2-a0e169de4812" />

### GitHub Actions
The repository has a simple workflow, which starts automatically on every `push` and `pull_request`. The job runs on `ubuntu-latest`, downloads the code with `actions/checkout@v4` and then checks the script with the command `bash -n count_files_homework.sh`, where `-n` only reads the script and looks for syntax errors.If there aren't erorrs, the job gets a green check mark.
The first run finished successfully.
<img width="1280" height="144" alt="image" src="https://github.com/user-attachments/assets/0e0266a8-dc75-40d9-9837-7118f83119eb" />
<img width="1280" height="529" alt="image" src="https://github.com/user-attachments/assets/0f1eaf8c-3d73-45d7-8bee-5c56bc58b85c" />

### Author

Zlata Zadumina, group PI-242
