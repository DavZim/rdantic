# Make a partial struct

All fields become optional and defaults are removed. A missing field
stays `NULL` rather than taking the original default.

## Usage

``` r
partial(.parent, .name = paste0("Partial", .spec(as_type(.parent))$name))
```

## Arguments

- .parent:

  A struct or S7 class.

- .name:

  The new struct name.

## Value

A constructor of class `typed_struct`.

## See also

[`struct()`](https://davzim.github.io/rdantic/reference/struct.md),
[`extend()`](https://davzim.github.io/rdantic/reference/extend.md)

## Examples

``` r
Post <- struct("Post", title = chr[1], draft = lgl[1] %default% TRUE)
PostPatch <- partial(Post)
patch <- PostPatch(title = "New title")
patch$draft # NULL, not TRUE
#> NULL
```
