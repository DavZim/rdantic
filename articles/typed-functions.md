# Typed functions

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

[`fn()`](https://davzim.github.io/rdantic/reference/fn.md) makes typed
functions that reject bad input and bad output before it spreads. Types
go where R puts defaults, `~ T` is the return type, and the last
expression is the body.

R’s regular functions do not enforce types on their arguments or return
values. If you want to enforce types on function arguments you need
assertions in the body of the function.
[`fn()`](https://davzim.github.io/rdantic/reference/fn.md) automates
this by checking the types before the body is executed. The return type
is checked after the body is executed, before it is returned to the
caller.

## Basics

``` r

# let's define a normal R function first
greet <- function(name, greeting = "Hello") {
  paste0(greeting, ", ", name, "!")
}

# now let's define the typed version
greet <- fn(
  # arguments: `name` is a required string, `greeting` falls back to "Hello"
  name = chr[1],
  greeting = chr[1] %default% "Hello",
  # return type: marked with `~`
  ~ chr[1],
  # the body: same as in any normal R function
  {
    paste0(greeting, ", ", name, "!")
  }
)
greet
#> <fn> (name: chr[1], greeting: chr[1] = "Hello") -> chr[1]

# `body()` shows the checking code, `fn_body()` the code you wrote
fn_body(greet)
#> {
#>     paste0(greeting, ", ", name, "!")
#> }
formals(greet)
#> $name
#> 
#> 
#> $greeting
#> [1] "Hello"
attr(greet, "ret")
#> <type> chr[1]

# the same function, compact
greet <- fn(name = chr[1], greeting = chr[1] %default% "Hello", ~ chr[1], {
  paste0(greeting, ", ", name, "!")
})

greet("Ada")
#> [1] "Hello, Ada!"
greet("Ada", "Hi")
#> [1] "Hi, Ada!"
greet("Ada", greeting = "Hi")
#> [1] "Hi, Ada!"

# Wrong input is rejected before the body runs:
greet("Ada", 3)
#> Error:
#> ! 1 validation problem in greet()
#>   greeting  expected chr[1], got num[1] 3
greet("Ada", times = 4)
#> Error in `greet()`:
#> ! unused argument (times = 4)
greet(c("Ada", "Bob"))
#> Error:
#> ! 1 validation problem in greet()
#>   name  expected chr[1], got chr[2]  -- length is 2, not 1
greet(42)
#> Error:
#> ! 1 validation problem in greet()
#>   name  expected chr[1], got num[1] 42
```

`%default%` works as for struct fields. An argument whose type accepts
`NULL` can be omitted.

## The result is checked

The value the function returns is checked against the return type, and
converted if that loses nothing. This also applies to an early
[`return()`](https://rdrr.io/r/base/function.html):

``` r

half <- fn(x = int[1], ~ int[1], { x / 2 })
half(4)     # 2 is a whole double, so it becomes 2L
#> [1] 2
half(3)     # 1.5 is not an integer
#> Error:
#> ! 1 validation problem in half()
#>   <return>  expected int[1], got num[1] 1.5  -- not a whole number

early <- fn(x = int[1], ~ int[1], { if (x < 0) return("negative"); x })
early(-1)
#> Error:
#> ! 1 validation problem in early()
#>   <return>  expected int[1], got chr[1] "negative"  -- strings are never parsed implicitly
```

## Typed `...`

A type on `...` checks every value passed through it. Values in `...`
are checked but not converted. All problems come in one error:

``` r

log_line <- fn(level = one_of("info", "warn"), ... = chr[1], ~ chr[1], {
  paste0("[", level, "] ", paste(..., collapse = " "))
})
log_line("info", "disk", "full")
#> [1] "[info] disk full"
log_line("debug", "disk", 3)
#> Error:
#> ! 2 validation problems in log_line()
#>   level  expected one_of("info", "warn"), got chr[1] "debug"
#>   ..2    expected chr[1], got num[1] 3
```

The argument names `.probs_`, `.types_`, `.ret_`, `.result_`, `.r_` and
`.missing_` are reserved for rdantic internals and are rejected:

``` r

fn(.probs_ = int[1], ~ int[1], { .probs_ })
#> Error:
#> ! argument name `.probs_` is reserved for rdantic's internals; choose a different name
```

## Turning checks off

Checks are built when the function is defined and cost microseconds per
call. To skip them, for example in a hot loop:

``` r

half <- fn(x = int[1], ~ int[1], { x / 2 })

half(3)
#> Error:
#> ! 1 validation problem in half()
#>   <return>  expected int[1], got num[1] 1.5  -- not a whole number
options(rdantic.check = FALSE)
half(3)   # no error
#> [1] 1.5
options(rdantic.check = TRUE)
```

## Functions as arguments and results

A function is just a value, so `typed_fn` accepts any function made by
[`fn()`](https://davzim.github.io/rdantic/reference/fn.md).
[`fn_type()`](https://davzim.github.io/rdantic/reference/fn_type.md) is
stricter and also checks the declared arguments and return type. It
compares declarations and never calls the function.

``` r

Order <- struct("Order",
  qty        = int[1][. > 0],
  unit_price = num[1][. >= 0]
)
# a type is named by how it is built, not by the variable it is assigned to,
# so give `Money` an explicit name to see it in error messages
Money <- type_from(
  "Money",
  function(x) is.numeric(x) && length(x) == 1 && !is.na(x) && x >= 0,
  coerce = as.numeric,
  json = "number",
  scalar = TRUE
)
pricing_rule <- fn_type(o = Order, ~ Money)

# a function that returns a typed function based on the kind of pricing rule
rule_for <- fn(kind = one_of("standard", "bulk", "clearance"), ~ pricing_rule, {
  switch(kind,
    standard  = fn(o = Order, ~ Money, { o$qty * o$unit_price }),
    bulk      = fn(o = Order, ~ Money, { o$qty * o$unit_price * 0.9 }),
    clearance = fn(o = Order, ~ Money, { o$qty * o$unit_price - 500 })
  )
})

invoice <- fn(o = Order, rule = pricing_rule, ~ Money, { round(rule(o), 2) })

order <- Order(qty = 3, unit_price = 19.99)
invoice(order, rule_for("bulk"))
#> [1] 53.97
```

`rule_for()` returns a typed function and `invoice()` takes one.
`pricing_rule` is the type of the function expected by `invoice()`,
created by
[`fn_type()`](https://davzim.github.io/rdantic/reference/fn_type.md).
The `clearance` rule is valid on the way in but returns a negative
amount:

``` r

invoice(order, rule_for("clearance"))
#> Error:
#> ! 1 validation problem in rule()
#>   <return>  expected Money, got num[1] -440.03
```

The error names `rule()` and `<return>`, the function and place where
the bad value was produced, not the outer call. Other mistakes stop
earlier:

``` r

rule_for("half off")             # bad argument
#> Error:
#> ! 1 validation problem in rule_for()
#>   kind  expected one_of("standard", "bulk", "clearance"), got chr[1] "half off"
invoice(order, function(o) 0)    # a function, but not a typed one
#> Error:
#> ! 1 validation problem in invoice()
#>   rule  expected <fn> (o: Order) -> Money, got function[1]

# a typed function with wrong types still throws an error
wrong_return <- fn(o = Order, ~ num[1], { o$qty * o$unit_price })
invoice(order, wrong_return)
#> Error:
#> ! 1 validation problem in invoice()
#>   rule  expected <fn> (o: Order) -> Money, got <fn> (o: Order) -> num[1]

wrong_types <- fn(o = num[1], ~ Money, { o })
invoice(order, wrong_types)
#> Error:
#> ! 1 validation problem in invoice()
#>   rule  expected <fn> (o: Order) -> Money, got <fn> (o: num[1]) -> Money
```
