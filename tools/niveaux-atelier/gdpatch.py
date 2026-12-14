"""Remplacements dans la copie du jeu, fins de ligne gardées. Usage : from gdpatch import Patch"""
import io


class Patch:
    def __init__(self, path):
        self.path = path
        raw = io.open(path, encoding='utf-8', newline='').read()
        self.crlf = '\r\n' in raw
        self.s = raw.replace('\r\n', '\n')

    def rep(self, old, new):
        n = self.s.count(old)
        assert n == 1, f'{self.path}: {n} fois : {old[:80]!r}'
        self.s = self.s.replace(old, new)
        return self

    def save(self):
        io.open(self.path, 'w', encoding='utf-8', newline='').write(self.s.replace('\n', '\r\n') if self.crlf else self.s)
