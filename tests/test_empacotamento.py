"""Regressões de empacotamento standalone (CorePulse.exe) e validação da tarefa elevada."""
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

RAIZ = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RAIZ / ".libs"))
sys.path.insert(0, str(RAIZ / "src"))

from corepulse import config, modo_jogo


class EmpacotamentoTests(unittest.TestCase):
    def test_comando_exec_em_modo_fonte(self):
        with patch.object(config, "congelado", return_value=False), \
             patch.object(config, "_pythonw", return_value=r"C:\Python\pythonw.exe"), \
             patch.object(config, "RAIZ", r"C:\Apps\CorePulse"):
            exe, args = config.comando_exec("--modo-jogo-admin")
            self.assertEqual(exe, r"C:\Python\pythonw.exe")
            self.assertEqual(args, r'"C:\Apps\CorePulse\corepulse.pyw" --modo-jogo-admin')
            self.assertEqual(
                config.argv_exec("--aguardar"),
                [r"C:\Python\pythonw.exe", r"C:\Apps\CorePulse\corepulse.pyw", "--aguardar"],
            )

    def test_comando_exec_em_modo_congelado(self):
        with patch.object(config, "congelado", return_value=True), \
             patch.object(config.sys, "executable", r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe"):
            exe, args = config.comando_exec("--modo-jogo-admin")
            self.assertEqual(exe, r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe")
            self.assertEqual(args, "--modo-jogo-admin")
            exe2, args2 = config.comando_exec()
            self.assertEqual(exe2, r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe")
            self.assertEqual(args2, "")
            self.assertEqual(
                config.argv_exec("--aguardar"),
                [r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe", "--aguardar"],
            )

    def test_tarefa_bate_xml_detecta_caminho_antigo(self):
        xml_antigo = (
            "<Exec>"
            "<Command>C:\\Python\\pythonw.exe</Command>"
            "<Arguments>&quot;D:\\Projetos\\CorePulse\\corepulse.pyw&quot; --modo-jogo-admin</Arguments>"
            "</Exec>"
        )
        self.assertFalse(
            modo_jogo._tarefa_bate_xml(
                xml_antigo,
                r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe",
                "--modo-jogo-admin",
            )
        )
        xml_novo = (
            "<Exec>"
            "<Command>C:\\Users\\Teste\\AppData\\Local\\Programs\\CorePulse\\CorePulse.exe</Command>"
            "<Arguments>--modo-jogo-admin</Arguments>"
            "</Exec>"
        )
        self.assertTrue(
            modo_jogo._tarefa_bate_xml(
                xml_novo,
                r"C:\Users\Teste\AppData\Local\Programs\CorePulse\CorePulse.exe",
                "--modo-jogo-admin",
            )
        )


if __name__ == "__main__":
    unittest.main()
