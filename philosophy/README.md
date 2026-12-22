# Ergot philosophy

Which arguments are valid? For the oldest kind, the syllogism, a computer can check every one.

```sh
python3 -m unittest discover -s tests
python3 syllogisms.py
```

A syllogism has two premises and a conclusion about three groups, such as "all men are mortal, Socrates is a man, so Socrates is mortal". Each line is one of four kinds (all, none, some, some not), and the premises can be arranged four ways. That makes 256 forms.

`syllogisms.py` tries every form against every possible world. Three groups cut the world into 8 regions, and all that matters is which regions have anything in them, so there are 256 worlds. A form is valid when no world makes the premises true and the conclusion false.

- 15 forms are valid in every world.
- 24 are valid when each group has at least one member. The extra 9 fail only when a group is empty: "all unicorns have horns" does not show that some horned thing exists.

`rules.py` decides the same 256 forms with the five rules of the medieval logic books and no worlds at all. The two programs share no code and agree on every form. Both lists match the 24 named forms of the textbooks, Barbara to Bamalip.

This is a textbook result, reproduced so the lane has a tested base. Whether "all" should assume the group has members is a choice of convention, not something the count settles.

A third check: `python3 solver.py` writes all 256 forms as [Plank](https://github.com/nulljosh/plank) contracts and lets `plank prove` (Z3) either prove each one for every world or return a world that breaks it. It finds the same 15 and 24. It needs `plank` 40 or newer and `z3`, and its test is skipped where they are missing. CI installs both, so it always runs there.
