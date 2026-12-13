# TODO

## Names that rwf changed

rwf renamed five misspelled names on 2026-12-10 (5dd59f4 "typos"): `compute_confidence_inteval`,
`compute_dissatenuation`, `parralel =`, `correlation_martix =` and `type = "collumn"`. These still
use the old names:

- the four copies of `code_rwf.R`, in `quarto/cat_irt_eap/R`, `quarto/example/R`,
  `quarto/illustration/R` and `quarto/validation/R`;
- `quarto/example/EXAMPLE_SELECTION_VALIDITY.Rmd` and its `_freeze`, which call
  `compute_dissatenuation()`.
