# -*- coding: utf-8 -*-
"""Ponto de entrada do executável congelado (CorePulse.exe), evitando colisão de nome com corepulse.pyw."""
import sys

from corepulse.app import main

if __name__ == "__main__":
    sys.exit(main())
