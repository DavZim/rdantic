# Extending rdantic: new_type()

``` r

library(rdantic)
#> 
#> Attaching package: 'rdantic'
#> The following object is masked from 'package:graphics':
#> 
#>     frame
#> The following object is masked from 'package:base':
#> 
#>     date
```

Most custom types need only
[`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md):
a predicate and maybe a coercion (see
[`vignette("types-in-depth")`](https://davzim.github.io/rdantic/articles/types-in-depth.md)).
[`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md)
is the lower-level constructor that `int`,
[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md) and
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md) are
built with. Use it when you want your own error message or your own JSON
Schema.

## A type is a closure

A type is a function that validates a value, with a `spec` attribute
holding its name and schema. `validate(x, path)` returns the value,
converted if needed, or a problem. `path` is where the value sits (for
example `$user$id`), so nested errors point to the right place.

``` r

even <- new_type(
  "even",
  validate = function(x, path) {
    if (!is.numeric(x)) return(problem(path, "even", type_of(x)))
    if (any(x %% 2 != 0)) {
      return(problem(path, "even", type_of(x), "use an even number"))
    }
    x
  },
  schema = function() list(type = "integer", multipleOf = 2)
)

even(c(2, 4))
#> [1] 2 4
```

`problem(path, expected, got, hint)` creates the problem message.
[`type_of()`](https://davzim.github.io/rdantic/reference/type_of.md)
describes a value the way rdantic’s own messages do:

``` r

even(3)
#> Error:
#> ! 1 validation problem in even
#>   <value>  expected even, got num[1]  -- use an even number
```

The type works in structs, unions and everywhere else:

``` r

Slot <- struct("Slot", n = even)
Slot(n = 3)
#> Error:
#> ! 1 validation problem in Slot
#>   $n  expected even, got num[1]  -- use an even number
schema(even)
#> $type
#> [1] "integer"
#> 
#> $multipleOf
#> [1] 2
```

## Which one?

| Need | Use |
|----|----|
| a predicate, maybe a coercion | [`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md) |
| own message or JSON Schema | [`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md) |
| exact values | [`one_of()`](https://davzim.github.io/rdantic/reference/one_of.md) |
| a record | [`struct()`](https://davzim.github.io/rdantic/reference/struct.md) |
