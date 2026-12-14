# Extend a struct

The child inherits the parent's fields and class. Repeat a field name to
replace its type.

## Usage

``` r
extend(.parent, ...)
```

## Arguments

- .parent:

  A struct or S7 class.

- ...:

  The child name, then any added or replacement fields.

## Value

A constructor of class `typed_struct`.

## See also

[`struct()`](https://davzim.github.io/rdantic/reference/struct.md),
[`partial()`](https://davzim.github.io/rdantic/reference/partial.md)

## Examples

``` r
Animal <- struct("Animal", name = chr[1], legs = int[1])
Bird <- extend(Animal, "Bird", can_fly = lgl[1])
tweety <- Bird(name = "Tweety", legs = 2, can_fly = TRUE)
inherits(tweety, "Animal") # TRUE
#> [1] TRUE
```
