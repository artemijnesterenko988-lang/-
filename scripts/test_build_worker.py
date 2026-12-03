#!/usr/bin/env python3
"""Fast offline tests for generated Android project templates."""
import os
import pathlib
import tempfile
import unittest

os.environ.setdefault("SUPABASE_URL", "https://example.invalid")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "test-only")
import build_worker


class GeneratedProjectTests(unittest.TestCase):
    def test_java_default_package_is_wrapped(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "Main.java").write_text(
                'public class Main { public static void main(String[] args) { System.out.println("OK"); } }',
                encoding="utf-8",
            )
            build_worker.prepare_java_project(root)
            java = root / "app/src/main/java/com/multicompiler/user/Main.java"
            activity = root / "app/src/main/java/com/multicompiler/app/MainActivity.java"
            self.assertTrue(java.exists())
            self.assertIn("package com.multicompiler.user;", java.read_text(encoding="utf-8"))
            self.assertIn("import com.multicompiler.user.Main;", activity.read_text(encoding="utf-8"))
            self.assertIn("Main.main(new String[0])", activity.read_text(encoding="utf-8"))
            self.assertTrue((root / "app/src/main/AndroidManifest.xml").exists())
            self.assertIn("com.android.application", (root / "app/build.gradle").read_text(encoding="utf-8"))

    def test_java_existing_package_is_preserved(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "Main.java").write_text(
                'package sample.demo; public class Main { public static void main(String[] args) {} }',
                encoding="utf-8",
            )
            build_worker.prepare_java_project(root)
            self.assertTrue((root / "app/src/main/java/sample/demo/Main.java").exists())

    def test_csharp_project_and_activity_are_generated(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "Program.cs").write_text(
                'using System; class Program { static void Main() { Console.WriteLine("OK"); } }',
                encoding="utf-8",
            )
            build_worker.prepare_csharp_project(root)
            project = root / "MultiCompiler.Generated.csproj"
            activity = root / "MainActivity.cs"
            self.assertTrue(project.exists())
            self.assertIn("net8.0-android", project.read_text(encoding="utf-8"))
            self.assertIn("MainLauncher = true", activity.read_text(encoding="utf-8"))
            self.assertIn("GetExecutingAssembly()", activity.read_text(encoding="utf-8"))

    def test_invalid_java_entrypoint_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "Main.java").write_text("public class Main {}", encoding="utf-8")
            with self.assertRaises(RuntimeError):
                build_worker.prepare_java_project(root)

    def test_invalid_csharp_entrypoint_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            (root / "Program.cs").write_text("class Program {}", encoding="utf-8")
            with self.assertRaises(RuntimeError):
                build_worker.prepare_csharp_project(root)


if __name__ == "__main__":
    unittest.main()
