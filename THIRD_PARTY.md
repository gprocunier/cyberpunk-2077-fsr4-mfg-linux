# Third-party material and redistribution boundaries

This repository contains original documentation, shell scripts, small configuration excerpts, and three user-captured Cyberpunk 2077 benchmark screenshots. It does not redistribute game files or vendor DLLs.

## Licensing of repository material

- Original shell scripts and configuration files are licensed under the MIT License in `LICENSES/MIT.txt`.
- Original prose and the original static-site design are licensed under CC BY 4.0 in `LICENSES/CC-BY-4.0.txt`.
- Cyberpunk 2077 screenshots and all depicted game art, trademarks, UI, and other third-party material are excluded from those grants.

## Cyberpunk 2077 imagery

The screenshots are shared as non-commercial technical reference material under CD PROJEKT RED's [Fan Content Guidelines](https://www.cdprojektred.com/en/fan-content). This project is unofficial and is not approved or endorsed by CD PROJEKT RED.

## Runtime components

Operators must obtain runtime components from their official sources and accept the applicable terms themselves:

- [OptiScaler](https://github.com/optiscaler/OptiScaler), GPL-3.0 project with separately licensed bundled SDK components.
- [DLSS Enabler](https://github.com/artur-graniszewski/DLSS-Enabler) and its implementation repository.
- [NVIDIA Streamline](https://github.com/NVIDIA-RTX/Streamline), whose repository includes NVIDIA's license terms.
- AMD FidelityFX payloads distributed with the selected OptiScaler build, subject to their included licenses.
- Intel XeSS/XeLL payloads distributed with the selected OptiScaler build, subject to their included licenses.
- Cyberpunk 2077 and its original Streamline files, supplied by the operator's own game installation.

Checksums in this repository identify the tested files. They are not a redistribution of those files and do not transfer any license.

## No credentialed download automation

The setup helper does not scrape Discord, Nexus Mods, browser cookies, or authenticated sessions. If an exact tested artifact lacks a durable unauthenticated URL, the operator supplies the archive path and the helper verifies its pinned hash.
