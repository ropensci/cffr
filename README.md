

<!-- README.md is generated from README.qmd. Please edit that file -->

# cffr <a href="https://docs.ropensci.org/cffr/"><img src="man/figures/logo.png" alt="cffr logo: blue hexagon with a network of nodes shaped like a brain" align="right" height="139"/></a>

<!-- badges: start -->

[![CRAN-status](https://www.r-pkg.org/badges/version/cffr)](https://CRAN.R-project.org/package=cffr)
[![CRAN-results](https://badges.cranchecks.info/worst/cffr.svg)](https://cran.r-project.org/web/checks/check_results_cffr.html)
[![Downloads](https://cranlogs.r-pkg.org/badges/grand-total/cffr?color=blue)](https://cran.r-project.org/package=cffr)
[![R-CMD-check](https://github.com/ropensci/cffr/actions/workflows/check-full.yaml/badge.svg)](https://github.com/ropensci/cffr/actions/workflows/check-full.yaml)
[![codecov](https://codecov.io/gh/ropensci/cffr/branch/main/graph/badge.svg?token=YRO3XL8RWK)](https://app.codecov.io/gh/ropensci/cffr)
[![r-universe](https://ropensci.r-universe.dev/badges/cffr)](https://ropensci.r-universe.dev/cffr)
[![CITATION-cff](https://github.com/ropensci/cffr/actions/workflows/cff-validator.yaml/badge.svg)](https://github.com/ropensci/cffr/actions/workflows/cff-validator.yaml)
[![DOI](https://joss.theoj.org/papers/10.21105/joss.03900/status.svg)](https://doi.org/10.21105/joss.03900)
[![Project Status: Active - The project has reached a stable, usable
state and is being actively
developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
![GitHub code size in
bytes](https://img.shields.io/github/languages/code-size/ropensci/cffr)
[![peer-review](https://badges.ropensci.org/463_status.svg)](https://github.com/ropensci/software-review/issues/463)

<!-- badges: end -->

**cffr** provides utilities to generate, read, write, modify and
validate Citation File Format metadata for **R** packages. It also
includes tools and examples for working with `*.cff` files more
generally.

## What is a `CITATION.cff` file?

A `CITATION.cff` file follows the [Citation File Format
(CFF)](https://citation-file-format.github.io/) ([Druskat et al.
2021](#ref-druskat_citation_2021)) (v1.2.0). It contains human- and
machine-readable citation metadata for software and datasets. Developers
can include it in a repository to explain how to cite their software.

This format is increasingly used in the software citation ecosystem.
[**GitHub**](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-citation-files),
[**Zenodo**](https://citation-file-format.github.io/#/supported-by-zenodo-)
and
[**Zotero**](https://citation-file-format.github.io/#/supported-by-zotero-)
support this citation format ([Druskat
2021](#ref-druskat_stephan_making_2021)). **GitHub** support is of
special interest:

<figure>

<img src="vignettes/tweet-1.png" class="mx-auto d-block"
data-fig-align="center" width="400"
alt="Nat Friedman’s announcement that adding a CITATION.cff file to a repository enables GitHub’s Cite this repository menu, shown below the post." />

<figcaption class="blockquote-footer">Nat Friedman (@natfriedman) July 27, 2021</figcaption>
</figure>

See [Enhanced support for citations on
**GitHub**](https://blog.github.com/news-insights/company-news/enhanced-support-citations-github/)
([Smith 2021](#ref-smith2021)) for more information.

### Related projects

[The CodeMeta Project](https://codemeta.github.io/) ([Jones et al.
2017](#ref-jones2017)) creates a concept vocabulary that can be used to
standardize the exchange of software metadata across repositories and
organizations. One of the many uses of a `codemeta.json` file (created
following the standards defined by The CodeMeta Project) is to provide
citation metadata such as title, authors, publication year and venue
([Fenner 2021](#ref-fenner2021)). The packages **codemeta** ([Boettiger
and Salmon 2021](#ref-codemeta)) and **codemetar** ([Boettiger and
Salmon 2026](#ref-codemetar2021)) can generate `codemeta.json` files
from **R** package metadata.

## The **cffr** package

**cffr** uses metadata from both your package’s `DESCRIPTION` file and
its `CITATION` file, if present. **cffr** works best if your package
passes `R CMD check` or `devtools::check()`.

As of 2026-12-28 there are at least 676 repositories on GitHub using
**cffr**. [Browse the search
results](https://github.com/search?q=cffr%20path%3A**%2FCITATION.cff&type=code).

### Installation

Install **cffr** from [CRAN](https://CRAN.R-project.org/package=cffr):

``` r
install.packages("cffr")
```

You can install the development version of **cffr** with:

``` r
pak::pak("ropensci/cffr")
```

Alternatively, you can install **cffr** from
[**r-universe**](https://ropensci.r-universe.dev/cffr):

``` r
# Install **cffr** in R.
install.packages(
  "cffr",
  repos = c("https://ropensci.r-universe.dev", "https://cloud.r-project.org")
)
```

### Example

Run `cff_write()` from your package directory to create a `cff` object,
write it to a `CITATION.cff` file and validate it in a single command:

``` r
library(cffr)

# For in-development packages.
cff_write()
#>
#> ✔ CITATION.cff generated.
#>
#> ══ Validating CFF ══════════════════════════════════════════════════════════════
#> ✔ CITATION.cff is valid.
```

**cffr** also provides custom print methods and helper functions for
customizing `CITATION.cff` files and integrating them into your
workflows.

This basic example shows how to create a `cff` object (see `?cff` for
more information). Here, we create a `cff` object from the metadata of
the **knitr** package:

``` r
library(cffr)

# Example with an installed package.
test <- cff_create("knitr")
```

<details>

<summary>

<code>CITATION.cff</code> for <strong>knitr</strong>
</summary>

    cff-version: 1.2.0
    message: 'To cite package "knitr" in publications use:'
    type: software
    license: GPL-1.0-only
    title: 'knitr: A General-Purpose Package for Dynamic Report Generation in R'
    version: '1.53'
    doi: 10.32614/CRAN.package.knitr
    abstract: Provides a general-purpose tool for dynamic report generation in R using
      Literate Programming techniques.
    authors:
    - family-names: Xie
      given-names: Yihui
      email: xie@yihui.name
      orcid: https://orcid.org/0000-0003-0645-5666
    preferred-citation:
      type: manual
      title: 'knitr: A General-Purpose Package for Dynamic Report Generation in R'
      authors:
      - family-names: Xie
        given-names: Yihui
        orcid: https://orcid.org/0000-0003-0645-5666
        email: xie@yihui.name
      year: '2026'
      notes: R package version 1.53
      url: https://yihui.org/knitr/
    repository: https://CRAN.R-project.org/package=knitr
    repository-code: https://github.com/yihui/knitr
    url: https://yihui.org/knitr/
    date-released: '2026-12-23'
    contact:
    - family-names: Xie
      given-names: Yihui
      email: xie@yihui.name
      orcid: https://orcid.org/0000-0003-0645-5666
    keywords:
    - dynamic-documents
    - knitr
    - literate-programming
    - r
    - r-package
    - rmarkdown
    - sweave
    references:
    - type: book
      title: Dynamic Documents with R and knitr
      authors:
      - family-names: Xie
        given-names: Yihui
      publisher:
        name: Chapman and Hall/CRC
        address: Boca Raton, Florida
      year: '2015'
      edition: 2nd
      notes: ISBN 978-1498716963
      url: https://yihui.org/knitr/
    - type: generic
      title: 'knitr: A Comprehensive Tool for Reproducible Research in R'
      authors:
      - family-names: Xie
        given-names: Yihui
      collection-title: Implementing Reproducible Computational Research
      collection-type: collection
      editors:
      - family-names: Stodden
        given-names: Victoria
      - family-names: Leisch
        given-names: Friedrich
      - family-names: Peng
        given-names: Roger D.
      publisher:
        name: Chapman and Hall/CRC
      year: '2014'
      notes: ISBN 978-1466561595
    - type: software
      title: 'R: A Language and Environment for Statistical Computing'
      notes: Depends
      url: https://www.R-project.org/
      authors:
      - name: R Core Team
        website: https://ror.org/02zz1nj61
      institution:
        name: R Foundation for Statistical Computing
        website: https://ror.org/05qewa988
        address: Vienna, Austria
      year: '2026'
      doi: 10.32614/R.manuals
      version: '>= 3.6.0'
    - type: software
      title: 'evaluate: Parsing and Evaluation Tools that Provide More Details than the
        Default'
      notes: Imports
      url: https://evaluate.r-lib.org/
      repository: https://CRAN.R-project.org/package=evaluate
      authors:
      - family-names: Wickham
        given-names: Hadley
        email: hadley@posit.co
      - family-names: Xie
        given-names: Yihui
        orcid: https://orcid.org/0000-0003-0645-5666
      year: '2025'
      doi: 10.32614/CRAN.package.evaluate
      version: '>= 1.0.0'
    - type: software
      title: 'highr: Syntax Highlighting for R Source Code'
      notes: Imports
      url: https://github.com/yihui/highr
      repository: https://CRAN.R-project.org/package=highr
      authors:
      - family-names: Xie
        given-names: Yihui
        email: xie@yihui.name
        orcid: https://orcid.org/0000-0003-0645-5666
      - family-names: Qiu
        given-names: Yixuan
      year: '2026'
      doi: 10.32614/CRAN.package.highr
      version: '>= 0.11'
    - type: software
      title: 'R: A Language and Environment for Statistical Computing'
      notes: Imports
      authors:
      - name: R Core Team
        website: https://ror.org/02zz1nj61
      institution:
        name: R Foundation for Statistical Computing
        website: https://ror.org/05qewa988
        address: Vienna, Austria
      year: '2026'
      doi: 10.32614/R.manuals
    - type: software
      title: 'xfun: Supporting Functions for Packages Maintained by ''Yihui Xie'''
      notes: Imports
      url: https://github.com/yihui/xfun
      repository: https://CRAN.R-project.org/package=xfun
      authors:
      - family-names: Xie
        given-names: Yihui
        email: xie@yihui.name
        orcid: https://orcid.org/0000-0003-0645-5666
      year: '2026'
      doi: 10.32614/CRAN.package.xfun
      version: '>= 0.52'
    - type: software
      title: 'yaml: Methods to Convert R Data to YAML and Back'
      notes: Imports
      url: https://yaml.r-lib.org
      repository: https://CRAN.R-project.org/package=yaml
      authors:
      - family-names: Stephens
        given-names: Jeremy
      - family-names: Simonov
        given-names: Kirill
      year: '2025'
      doi: 10.32614/CRAN.package.yaml
      version: '>= 2.1.19'
    - type: software
      title: 'bslib: Custom ''Bootstrap'' ''Sass'' Themes for ''shiny'' and ''rmarkdown'''
      notes: Suggests
      url: https://rstudio.github.io/bslib/
      repository: https://CRAN.R-project.org/package=bslib
      authors:
      - family-names: Sievert
        given-names: Carson
        email: carson@posit.co
        orcid: https://orcid.org/0000-0002-4958-2844
      - family-names: Cheng
        given-names: Joe
        email: joe@posit.co
      - family-names: Aden-Buie
        given-names: Garrick
        email: garrick@posit.co
        orcid: https://orcid.org/0000-0002-7111-0077
      year: '2026'
      doi: 10.32614/CRAN.package.bslib
    - type: software
      title: 'DBI: R Database Interface'
      notes: Suggests
      url: https://dbi.r-dbi.org
      repository: https://CRAN.R-project.org/package=DBI
      authors:
      - name: R Special Interest Group on Databases (R-SIG-DB)
      - family-names: Wickham
        given-names: Hadley
      - family-names: Müller
        given-names: Kirill
        email: kirill@cynkra.com
        orcid: https://orcid.org/0000-0002-1416-3412
      year: '2026'
      doi: 10.32614/CRAN.package.DBI
      version: '>= 0.4-1'
    - type: software
      title: 'digest: Create Compact Hash Digests of R Objects'
      notes: Suggests
      url: https://eddelbuettel.github.io/digest/
      repository: https://CRAN.R-project.org/package=digest
      authors:
      - family-names: Eddelbuettel
        given-names: Dirk
        email: edd@debian.org
        orcid: https://orcid.org/0000-0001-6419-907X
      year: '2025'
      doi: 10.32614/CRAN.package.digest
    - type: software
      title: 'gifski: Highest Quality GIF Encoder'
      notes: Suggests
      url: https://r-rust.r-universe.dev/gifski
      repository: https://CRAN.R-project.org/package=gifski
      authors:
      - family-names: Ooms
        given-names: Jeroen
        email: jeroenooms@gmail.com
        orcid: https://orcid.org/0000-0002-4035-0289
      - name: Kornel Lesiński
      - name: Authors of the dependency Rust crates
      year: '2025'
      doi: 10.32614/CRAN.package.gifski
    - type: software
      title: 'htmlwidgets: HTML Widgets for R'
      notes: Suggests
      url: https://github.com/ramnathv/htmlwidgets
      repository: https://CRAN.R-project.org/package=htmlwidgets
      authors:
      - family-names: Vaidyanathan
        given-names: Ramnath
      - family-names: Xie
        given-names: Yihui
      - family-names: Allaire
        given-names: JJ
      - family-names: Cheng
        given-names: Joe
        email: joe@posit.co
      - family-names: Sievert
        given-names: Carson
        email: carson@posit.co
        orcid: https://orcid.org/0000-0002-4958-2844
      - family-names: Russell
        given-names: Kenton
      year: '2023'
      doi: 10.32614/CRAN.package.htmlwidgets
      version: '>= 0.7'
    - type: software
      title: 'jpeg: Read and write JPEG images'
      notes: Suggests
      url: https://www.rforge.net/jpeg/
      repository: https://CRAN.R-project.org/package=jpeg
      authors:
      - family-names: Urbanek
        given-names: Simon
        email: Simon.Urbanek@r-project.org
        orcid: https://orcid.org/0000-0003-2297-1732
      year: '2026'
      doi: 10.32614/CRAN.package.jpeg
    - type: software
      title: 'magick: Advanced Graphics and Image-Processing in R'
      notes: Suggests
      url: https://docs.ropensci.org/magick/
      repository: https://CRAN.R-project.org/package=magick
      authors:
      - family-names: Ooms
        given-names: Jeroen
        email: jeroenooms@gmail.com
        orcid: https://orcid.org/0000-0002-4035-0289
      year: '2026'
      doi: 10.32614/CRAN.package.magick
    - type: software
      title: 'litedown: A Lightweight Version of R Markdown'
      notes: Suggests
      url: https://github.com/yihui/litedown
      repository: https://CRAN.R-project.org/package=litedown
      authors:
      - family-names: Xie
        given-names: Yihui
        email: xie@yihui.name
        orcid: https://orcid.org/0000-0003-0645-5666
      year: '2026'
      doi: 10.32614/CRAN.package.litedown
      version: '>= 0.10'
    - type: software
      title: 'mirai: Minimalist Async Evaluation Framework for R'
      notes: Suggests
      url: https://mirai.r-lib.org
      repository: https://CRAN.R-project.org/package=mirai
      authors:
      - family-names: Gao
        given-names: Charlie
        email: charlie.gao@posit.co
        orcid: https://orcid.org/0000-0002-0750-061X
      year: '2026'
      doi: 10.32614/CRAN.package.mirai
    - type: software
      title: 'otel: OpenTelemetry R API'
      notes: Suggests
      url: https://otel.r-lib.org
      repository: https://CRAN.R-project.org/package=otel
      authors:
      - family-names: Csárdi
        given-names: Gábor
        email: csardi.gabor@gmail.com
      year: '2026'
      doi: 10.32614/CRAN.package.otel
    - type: software
      title: 'png: Read and write PNG images'
      notes: Suggests
      url: https://www.rforge.net/png/
      repository: https://CRAN.R-project.org/package=png
      authors:
      - family-names: Urbanek
        given-names: Simon
        email: Simon.Urbanek@r-project.org
        orcid: https://orcid.org/0000-0003-2297-1732
      year: '2026'
      doi: 10.32614/CRAN.package.png
    - type: software
      title: 'ragg: Graphic Devices Based on AGG'
      notes: Suggests
      url: https://ragg.r-lib.org
      repository: https://CRAN.R-project.org/package=ragg
      authors:
      - family-names: Pedersen
        given-names: Thomas Lin
        email: thomas.pedersen@posit.co
        orcid: https://orcid.org/0000-0002-5147-4711
      - family-names: Shemanarev
        given-names: Maxim
      year: '2026'
      doi: 10.32614/CRAN.package.ragg
      version: '>= 1.5.0'
    - type: software
      title: 'reticulate: Interface to ''Python'''
      notes: Suggests
      url: https://rstudio.github.io/reticulate/
      repository: https://CRAN.R-project.org/package=reticulate
      authors:
      - family-names: Kalinowski
        given-names: Tomasz
        email: tomasz@posit.co
      - family-names: Ushey
        given-names: Kevin
        email: kevin@posit.co
      - family-names: Allaire
        given-names: JJ
        email: jj@posit.co
      - family-names: Tang
        given-names: Yuan
        email: terrytangyuan@gmail.com
        orcid: https://orcid.org/0000-0001-5243-233X
      year: '2026'
      doi: 10.32614/CRAN.package.reticulate
      version: '>= 1.4'
    - type: software
      title: 'RSQLite: SQLite Interface for R'
      notes: Suggests
      url: https://rsqlite.r-dbi.org
      repository: https://CRAN.R-project.org/package=RSQLite
      authors:
      - family-names: Müller
        given-names: Kirill
        email: kirill@cynkra.com
        orcid: https://orcid.org/0000-0002-1416-3412
      - family-names: Wickham
        given-names: Hadley
      - family-names: James
        given-names: David A.
      - family-names: Falcon
        given-names: Seth
      year: '2026'
      doi: 10.32614/CRAN.package.RSQLite
    - type: software
      title: 'rlang: Functions for Base Types and Core R and ''Tidyverse'' Features'
      notes: Suggests
      url: https://rlang.r-lib.org
      repository: https://CRAN.R-project.org/package=rlang
      authors:
      - family-names: Henry
        given-names: Lionel
        email: lionel@posit.co
      - family-names: Wickham
        given-names: Hadley
        email: hadley@posit.co
      year: '2026'
      doi: 10.32614/CRAN.package.rlang
    - type: software
      title: 'rmarkdown: Dynamic Documents for R'
      notes: Suggests
      url: https://pkgs.rstudio.com/rmarkdown/
      repository: https://CRAN.R-project.org/package=rmarkdown
      authors:
      - family-names: Allaire
        given-names: JJ
        email: jj@posit.co
      - family-names: Xie
        given-names: Yihui
        email: xie@yihui.name
        orcid: https://orcid.org/0000-0003-0645-5666
      - family-names: Dervieux
        given-names: Christophe
        email: cderv@posit.co
        orcid: https://orcid.org/0000-0003-4474-2498
      - family-names: McPherson
        given-names: Jonathan
        email: jonathan@posit.co
      - family-names: Luraschi
        given-names: Javier
      - family-names: Ushey
        given-names: Kevin
        email: kevin@posit.co
      - family-names: Atkins
        given-names: Aron
        email: aron@posit.co
      - family-names: Wickham
        given-names: Hadley
        email: hadley@posit.co
      - family-names: Cheng
        given-names: Joe
        email: joe@posit.co
      - family-names: Chang
        given-names: Winston
        email: winston@posit.co
      - family-names: Iannone
        given-names: Richard
        email: rich@posit.co
        orcid: https://orcid.org/0000-0003-3925-190X
      year: '2026'
      doi: 10.32614/CRAN.package.rmarkdown
    - type: software
      title: 'sass: Syntactically Awesome Style Sheets (''Sass'')'
      notes: Suggests
      url: https://rstudio.github.io/sass/
      repository: https://CRAN.R-project.org/package=sass
      authors:
      - family-names: Cheng
        given-names: Joe
        email: joe@posit.co
      - family-names: Mastny
        given-names: Timothy
        email: tim.mastny@gmail.com
      - family-names: Iannone
        given-names: Richard
        email: rich@posit.co
        orcid: https://orcid.org/0000-0003-3925-190X
      - family-names: Schloerke
        given-names: Barret
        email: barret@posit.co
        orcid: https://orcid.org/0000-0001-9986-114X
      - family-names: Sievert
        given-names: Carson
        email: carson@posit.co
        orcid: https://orcid.org/0000-0002-4958-2844
      year: '2026'
      doi: 10.32614/CRAN.package.sass
    - type: software
      title: 'showtext: Using Fonts More Easily in R Graphs'
      notes: Suggests
      url: https://github.com/yixuan/showtext
      repository: https://CRAN.R-project.org/package=showtext
      authors:
      - family-names: Qiu
        given-names: Yixuan
        email: yixuan.qiu@cos.name
      year: '2026'
      doi: 10.32614/CRAN.package.showtext
    - type: software
      title: 'styler: Non-Invasive Pretty Printing of R Code'
      notes: Suggests
      url: https://styler.r-lib.org
      repository: https://CRAN.R-project.org/package=styler
      authors:
      - family-names: Müller
        given-names: Kirill
        email: kirill@cynkra.com
        orcid: https://orcid.org/0000-0002-1416-3412
      - family-names: Walthert
        given-names: Lorenz
        email: lorenz.walthert@icloud.com
      - family-names: Patil
        given-names: Indrajeet
        email: patilindrajeet.science@gmail.com
        orcid: https://orcid.org/0000-0003-1995-6531
      year: '2025'
      doi: 10.32614/CRAN.package.styler
      version: '>= 1.2.0'
    - type: software
      title: 'tibble: Simple Data Frames'
      notes: Suggests
      url: https://tibble.tidyverse.org/
      repository: https://CRAN.R-project.org/package=tibble
      authors:
      - family-names: Müller
        given-names: Kirill
        email: kirill@cynkra.com
        orcid: https://orcid.org/0000-0002-1416-3412
      - family-names: Wickham
        given-names: Hadley
        email: hadley@rstudio.com
      year: '2026'
      doi: 10.32614/CRAN.package.tibble
    - type: software
      title: 'tinytex: Helper Functions to Install and Maintain TeX Live, and Compile
        LaTeX Documents'
      notes: Suggests
      url: https://github.com/rstudio/tinytex
      repository: https://CRAN.R-project.org/package=tinytex
      authors:
      - family-names: Xie
        given-names: Yihui
        email: xie@yihui.name
        orcid: https://orcid.org/0000-0003-0645-5666
      year: '2026'
      doi: 10.32614/CRAN.package.tinytex
      version: '>= 0.56'
    - type: software
      title: 'webshot: Take Screenshots of Web Pages'
      notes: Suggests
      url: https://wch.github.io/webshot/
      repository: https://CRAN.R-project.org/package=webshot
      authors:
      - family-names: Chang
        given-names: Winston
        email: winston@rstudio.com
      year: '2023'
      doi: 10.32614/CRAN.package.webshot
    - type: software
      title: 'rstudioapi: Safely Access the RStudio API'
      notes: Suggests
      url: https://rstudio.github.io/rstudioapi/
      repository: https://CRAN.R-project.org/package=rstudioapi
      authors:
      - family-names: Ushey
        given-names: Kevin
        email: kevin@rstudio.com
      - family-names: Allaire
        given-names: JJ
        email: jj@posit.co
      - family-names: Wickham
        given-names: Hadley
        email: hadley@posit.co
      - family-names: Ritchie
        given-names: Gary
        email: gary@posit.co
      year: '2026'
      doi: 10.32614/CRAN.package.rstudioapi
    - type: software
      title: 'svglite: An ''SVG'' Graphics Device'
      notes: Suggests
      url: https://svglite.r-lib.org
      repository: https://CRAN.R-project.org/package=svglite
      authors:
      - family-names: Wickham
        given-names: Hadley
        email: hadley@posit.co
      - family-names: Henry
        given-names: Lionel
        email: lionel@posit.co
      - family-names: Pedersen
        given-names: Thomas Lin
        email: thomas.pedersen@posit.co
        orcid: https://orcid.org/0000-0002-5147-4711
      - family-names: Luciani
        given-names: T Jake
        email: jake@apache.org
      - family-names: Decorde
        given-names: Matthieu
        email: matthieu.decorde@ens-lyon.fr
      - family-names: Lise
        given-names: Vaudor
        email: lise.vaudor@ens-lyon.fr
      year: '2026'
      doi: 10.32614/CRAN.package.svglite

</details>

We can validate the result using `cff_validate()`:

``` r
cff_validate(test)
#> ══ Validating CFF ══════════════════════════════════════════════════════════════
```

See the [reference
documentation](https://docs.ropensci.org/cffr/reference/index.html) and
`vignette("cffr", package = "cffr")` to learn more about working with
`cff` objects.

### Keep your `CITATION.cff` file up to date

#### **GitHub Actions**

The easiest way to keep your `CITATION.cff` file up to date is to use
**GitHub Actions**. Use `cff_gha_update()` to install a **GitHub
Actions** workflow that updates your `CITATION.cff` file in the
following cases:

- When you publish a new release of the package on **GitHub**.
- Each time you push changes to your `DESCRIPTION` or `inst/CITATION`
  files to the `main` or `master` branch.
- When you run the workflow manually.

``` r
cff_gha_update()

#> ✔ Workflow installed at ./.github/workflows/update-citation-cff.yaml.
#> ℹ Adding .github to .Rbuildignore.
```

See the [example workflow
file](https://github.com/ropensci/cffr/blob/main/.github/workflows/update-citation-cff.yaml).

#### Git pre-commit hook

[![](https://lifecycle.r-lib.org/articles/figures/lifecycle-experimental.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)

You can also use a [Git pre-commit
hook](https://git-scm.com/book/en/v2/Customizing-Git-Git-Hooks#_committing_workflow_hooks):

> The `pre-commit` hook is run first, before you even type in a commit
> message. It is used to inspect the snapshot that is about to be
> committed, to see if you have forgotten something, to make sure tests
> run or to examine whatever you need to inspect in the code. Exiting
> non-zero from this hook aborts the commit, although you can bypass it
> with `git commit --no-verify`.

Install a pre-commit hook with `cff_git_hook_install()`. This function
requires the **usethis** package.

### Learn more

Check the following articles to learn more about **cffr**:

- [cffr: Create a CITATION.cff file for your R
  package](https://ropensci.org/blog/2021/11/23/cffr/) ([Hernangómez
  2021a](#ref-hernangomez_cffr_2021))
- [How I test cffr on about 2,000 packages using **GitHub Actions** and
  **r-universe**](https://ropensci.org/blog/2021/11/23/how-i-test-cffr/)
  ([Hernangómez 2021b](#ref-hernangomez_test_2021))

## Related packages

- **citation** ([Dietrich and Leoncio 2025](#ref-citation22)) includes
  an `r2cff()` function that creates a `CITATION.cff` file using the
  information in your `DESCRIPTION` file. It also provides minimal
  validity checks.
- **handlr** ([Chamberlain and Wiernik 2025](#ref-handlr)) is a tool for
  converting among citation formats, including `*.cff` files.
- **codemeta** ([Boettiger and Salmon 2021](#ref-codemeta)) /
  **codemetar** ([Boettiger and Salmon 2026](#ref-codemetar2021))
  provide similar tools for creating `codemeta.json` files, another
  format for storing and sharing software metadata.

## Code of conduct

The **cffr** project is released with a [Contributor Code of
Conduct](https://docs.ropensci.org/cffr/CODE_OF_CONDUCT.html). By
contributing to this project, you agree to abide by its terms.

## Citation

Hernangómez D (2021). “cffr: Generate Citation File Format Metadata for
R Packages.” *Journal of Open Source Software*, 6(67), 3900.
<https://doi.org/10.21105/joss.03900>

A **BibTeX** entry for **LaTeX** users is:

``` bibtex
@article{hernangomez2021,
    title        = {{cffr}: Generate Citation File Format Metadata for {R} Packages},
    author       = {Diego Hernangómez},
    year         = 2021,
    journal      = {Journal of Open Source Software},
    publisher    = {The Open Journal},
    volume       = 6,
    number       = 67,
    pages        = 3900,
    doi          = {10.21105/joss.03900},
    url          = {https://doi.org/10.21105/joss.03900}
}
```

You can also use the [citation provided by
**GitHub**](https://github.com/ropensci/cffr), which is generated from
the information in a `CITATION.cff` file created with **cffr**. See
[About CITATION
files](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-citation-files)
for more information.

## References

<div id="refs" class="references csl-bib-body hanging-indent">

<div id="ref-codemeta" class="csl-entry">

Boettiger, Carl, and Maëlle Salmon. 2021.
*<span class="nocase">codemeta</span>: A Smaller
<span class="nocase">codemetar</span> Package*.
<https://doi.org/10.32614/CRAN.package.codemeta>.

</div>

<div id="ref-codemetar2021" class="csl-entry">

Boettiger, Carl, and Maëlle Salmon. 2026.
*<span class="nocase">codemetar</span>: Generate ’CodeMeta’ Metadata for
R Packages*. <https://doi.org/10.32614/CRAN.package.codemetar>.

</div>

<div id="ref-handlr" class="csl-entry">

Chamberlain, Scott, and Brenton M. Wiernik. 2025.
*<span class="nocase">handlr</span>: Convert Among Citation Formats*.
<https://doi.org/10.32614/CRAN.package.handlr>.

</div>

<div id="ref-citation22" class="csl-entry">

Dietrich, Jan Philipp, and Waldir Leoncio. 2025.
*<span class="nocase">citation</span>: Software Citation Tools*.
<https://doi.org/10.32614/CRAN.package.citation>.

</div>

<div id="ref-druskat_stephan_making_2021" class="csl-entry">

Druskat, Stephan. 2021. *Making Software Citation Easi(er) - The
Citation File Format and Its Integrations*. Version 1. Zenodo.
<https://doi.org/10.5281/zenodo.5529914>.

</div>

<div id="ref-druskat_citation_2021" class="csl-entry">

Druskat, Stephan, Jurriaan H. Spaaks, Neil Chue Hong, et al. 2021.
*Citation File Format*. Version 1.2.0. Zenodo.
<https://doi.org/10.5281/zenodo.5171937>.

</div>

<div id="ref-fenner2021" class="csl-entry">

Fenner, Martin. 2021. *We Need Your Feedback: Aligning the CodeMeta
Vocabulary for Scientific Software with Schema.org*.
<https://doi.org/10.5438/a49j-x692>.

</div>

<div id="ref-hernangomez_cffr_2021" class="csl-entry">

Hernangómez, Diego. 2021a. *<span class="nocase">cffr</span>: Create a
<span class="nocase">CITATION.cff</span> File for Your R Package*.
rOpenSci. <https://doi.org/10.59350/p37gh-f4s56>.

</div>

<div id="ref-hernangomez_test_2021" class="csl-entry">

Hernangómez, Diego. 2021b. *How i Test <span class="nocase">cffr</span>
on about 2,000 Packages Using GitHub Actions and
<span class="nocase">R-universe</span>*. rOpenSci.
<https://doi.org/10.59350/8bpby-4aw08>.

</div>

<div id="ref-jones2017" class="csl-entry">

Jones, Matthew B, Carl Boettiger, Abby Cabunoc Mayes, et al. 2017.
*CodeMeta: An Exchange Schema for Software Metadata*. Version 2.0. KNB
Data Repository. <https://doi.org/10.5063/schema/codemeta-2.0>.

</div>

<div id="ref-smith2021" class="csl-entry">

Smith, Arfon. 2021. *Enhanced Support for Citations on
GitHub*.[https://blog.github.com/news-insights/company-news/enhanced-support-citations-github/
](
		https://blog.github.com/news-insights/company-news/enhanced-support-citations-github/
	).

</div>

</div>
