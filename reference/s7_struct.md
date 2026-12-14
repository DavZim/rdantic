# Define an S7 class with rdantic field types

Fields use rdantic types and are checked on construction and property
assignment. Use
[`as_s7_class()`](https://davzim.github.io/rdantic/reference/as_s7_class.md)
to convert an existing struct instead.

## Usage

``` r
s7_struct(
  .name,
  ...,
  .description = NULL,
  .parent = NULL,
  .extra = c("ignore", "forbid")
)
```

## Arguments

- .name:

  A single class name.

- ...:

  Named fields and their types.

- .description:

  The JSON Schema description, or `NULL`.

- .parent:

  An S7 parent class, or `NULL`.

- .extra:

  `ignore` drops unknown input fields; `forbid` rejects them.

## Value

An S7 class.

## See also

[`as_s7_class()`](https://davzim.github.io/rdantic/reference/as_s7_class.md),
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md)

## Examples

``` r
if (requireNamespace("S7", quietly = TRUE)) {
  library(S7)
  Account <- s7_struct("Account", id = int[1], credit = num[1] %default% 0)
  account <- Account(id = 1)
  account@credit # 0, the default
  account@credit <- 10L # stored as double
  typeof(account@credit)
  try(account@id <- "bad")

  # cross-field checks: put an S7 validator on a parent class
  RangeBase <- new_class(
    "RangeBase",
    abstract = TRUE,
    validator = function(self) if (self@lo > self@hi) "lo must be <= hi"
  )
  Range <- s7_struct(
    "Range",
    lo = num[1],
    hi = num[1],
    .parent = RangeBase
  )
  Range(lo = 1, hi = 3)
  try(Range(lo = "a", hi = 1)) # field types: rdantic
  try(Range(lo = 3, hi = 1)) # relation between fields: S7 validator

  # the pure rdantic version of the same check uses a rule on a struct
  RangeR <- struct("Range", lo = num[1], hi = num[1])[.$lo <= .$hi]
  from_list(RangeR, list(lo = 1, hi = 3))
  try(from_list(RangeR, list(lo = 3, hi = 1)))
}
#> Error : 1 validation problem in <Account>
#>   @id  expected int[1], got chr[1] "bad"  -- strings are never parsed implicitly
#> Error : 1 validation problem in <Range>
#>   @lo  expected num[1], got chr[1] "a"  -- strings are never parsed implicitly
#> Error in Range(lo = 3, hi = 1) : <Range> object is invalid:
#> - lo must be <= hi
#> Error : 1 validation problem in Range[.$lo <= .$hi]
#>   <value>  expected Range[.$lo <= .$hi], got <Range>  -- `.$lo <= .$hi` is FALSE
```
