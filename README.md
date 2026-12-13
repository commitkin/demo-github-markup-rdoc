# RDoc’s formatter change and GitHub Markup

[Open replay PR](https://github.com/commitkin/demo-rdoc/pull/1) · [Commitkin check](https://github.com/commitkin/demo-rdoc/pull/1/checks?check_run_id=151156364275) · [Hosted output](demo/evidence/comparison.log) · [Independent local runs](demo/evidence/control.log)

GitHub Markup passed an RDoc options object to the HTML formatter. [RDoc #1623](https://github.com/ruby/rdoc/pull/1623) switched that constructor to keywords on February 22, 2026. The change reached [8.0.0 on June 26](https://rubygems.org/gems/rdoc/versions/8.0.0). This replay concerns one fixture in the open-source library. It says nothing about GitHub service availability.

## Inputs and scope

| Source | Demo commit |
| --- | --- |
| [RDoc parent](https://github.com/ruby/rdoc/commit/84b0900bd141cb6b3713e5b9af83348c3567ca20) | [8ae97c26867d](https://github.com/commitkin/demo-rdoc/commit/8ae97c26867d35720fcd2c3169c429464978abd8) |
| [RDoc formatter change](https://github.com/ruby/rdoc/commit/08036aac29d220d54eccec3497767f78d7019197) | [4615382a569c](https://github.com/commitkin/demo-rdoc/commit/4615382a569cb29e3f1859fbb1e095b97456d45b) |
| [GitHub Markup before #2104](https://github.com/github/markup/tree/84e47f9a64c993f8f3f91be639231f02aa4df730) | [52f97343e958](https://github.com/commitkin/demo-github-markup-rdoc/tree/52f97343e9585e147853ac7bce58ab64e718c22b) |

The producer copies the gemspec, package files and tests. Both lib trees match their respective upstream trees. The 24-file diff has upstream’s stable patch ID `e48dea8ce8034febf52d73d3d0e47b16d65ff616`. Both builds identify as 7.2.0.

The consumer preserves the entire lib tree, [original test](test/markup_test.rb#L51-L80), [input](test/markups/README.rdoc) and [expected HTML](test/markups/README.rdoc.html). The command is `bundle exec rake test TESTOPTS=--name=test_rdoc`. The Rakefile omits packaging tasks. A focused bundle retains the development lock’s relevant versions, uses extension detection without optional Linguist and pins psych and RBS across runs to cover both dependency sets. The replay uses Bundler 2.6.9 with Ruby 3.4.8 on x86-64 Linux. This reconstructs a test environment, outside the full CI matrix.

On October 15, [#2104](https://github.com/github/markup/pull/2104) added a runtime requirement below 8. Our earlier snapshot has no runtime RDoc requirement. Its development Gemfile already required ~> 7.2.0, retained for the commit comparison. Only the published 8.0.0 runs replace that requirement with = 8.0.0. [#2109](https://github.com/github/markup/pull/2109) later allowed versions below 9 and changed the renderer.

## What ran

The hosted check passed on the parent and failed twice at ToHtml#initialize on the proposed merge. The Actions job succeeded in delivering that result. Commitkin marked the PR check as failed.

Run `bash demo/replay.sh` with Docker, Git, Bash, curl, tar and shasum. The script verifies the pinned runner adapter and published gem downloads, prepares dependencies once, and runs each test offline in a fresh container. [Local output](demo/evidence/control.log) starts with the test attempts and omits repetitive macOS tar metadata warnings.

| RDoc | Renderer | Result |
| --- | --- | --- |
| Parent | Original | Two assertions passed |
| Candidate | Original | Same ArgumentError twice |
| Candidate | [Only the zero-argument call](demo/zero.patch) | Two assertions passed |
| Candidate | [Merged renderer](demo/merged.patch) | Still raises because 7.2.0 selects the positional call |
| Published 7.2.0 | Original and merged | Both passed |
| Published 8.0.0 | Original, then merged | ArgumentError, then two passing assertions |

The [merged renderer](https://github.com/github/markup/blob/d5331d0f325799a191c04aff23f6a6cecc237532/lib/github/markup/rdoc.rb) passes positional options only for RDoc 4–7. No version was overridden.

## Provenance

During gem builds RubyGems warns about a previously loaded version constant. The test runs in a fresh container. Its [helper](test/test_helper.rb) replaces the whole-suite SimpleCov threshold, checks the activated spec and loaded RDoc files, prints the formatter’s source path and digest, and strips only the random installation prefix from Minitest backtraces. The candidate’s packaged SHA-256 begins with `57f568085f41` in both the hosted comparison and the independent local control. Its loaded formatter begins with `9e0d4d4be9a0`, distinct from the parent and published 7.2.0. The active gem was never the default copy.

The dependency content digest is constant within each prepared environment. Independent installations have different content digests, with the same non-RDoc package versions. The logs include both the digests and resolved bundles.
