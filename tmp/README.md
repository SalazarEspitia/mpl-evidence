# tmp/

Folders for a CI run on a temporary branch (`tmp-*`): a finding still being made, or a check that won't be kept. A
folder here runs like one in `findings/` (`./ev run NAME`, the workflows' `folder` input), but it is never listed in
`findings/README.md`.

On `main` this folder holds only this file: the CI's index job fails when `tmp/` holds a folder. A temporary folder
becomes a finding by moving it to `findings/` (with a `GROUP` in its manifest), or is deleted with its branch.
