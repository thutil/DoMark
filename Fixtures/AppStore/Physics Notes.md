# Wave Equations

Lecture notes, week 6. Formulas are drawn natively — no web view, no waiting.

## The wave equation

A disturbance $u(x, t)$ travelling at speed $c$ satisfies

$$
\frac{\partial^2 u}{\partial t^2} = c^2 \, \frac{\partial^2 u}{\partial x^2}
$$

with the general solution $u(x,t) = f(x - ct) + g(x + ct)$.

## Energy of a string

$$
E = \frac{1}{2} \int_0^L \left( \mu \, u_t^2 + T \, u_x^2 \right) dx
$$

## Fourier series

Any periodic signal can be written as

$$
f(x) = \frac{a_0}{2} + \sum_{n=1}^{\infty} \left( a_n \cos nx + b_n \sin nx \right)
$$

## Constants

| Symbol | Meaning | Value |
|:---:|---|---:|
| $c$ | Speed of light | $2.998 \times 10^8$ m/s |
| $h$ | Planck constant | $6.626 \times 10^{-34}$ J·s |
| $k_B$ | Boltzmann constant | $1.381 \times 10^{-23}$ J/K |
