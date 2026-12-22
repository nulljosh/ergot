# Ergot philosophy

Python 3.9+, standard library only. The first study is formal logic: which classical syllogisms are valid.

- `syllogisms.py` decides each of the 256 forms by trying all 256 worlds. `rules.py` decides them by the traditional rule book. They share no code and must agree.
- Test: `python3 -m unittest discover -s tests`. Study: `python3 syllogisms.py`.
- The published list in the test is spelled as mnemonic names (Barbara, Celarent), so the letters are read from the source, not typed from memory.
- Philosophy has few results a computer can check. Take only questions with a finite, exact answer, and say plainly when a result depends on a convention, as this one does on empty groups.
