import importlib
import json
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

from generators.generate_hako_pdu_msgs.code_generator import convert_snake, to_pascal_case
from generators.generate_hako_pdu_msgs.offset_parser import parse_offset_file
from generators.generate_hako_pdu_msgs.validate_generated_artifacts import (
    ensure_cpp_oracle_tools,
    run_godot_cpp_bridge_script,
)


# Case name, package, message, end of the fixed fields, logical heap size.
# The sizes are independent of the generated encoders. The payload reference
# comes from pdu_alignment_cpp_dump, using the native C++ converters.
CASES = (
    ("uint8", "std_msgs", "UInt8", 1, 0),
    ("empty", "std_msgs", "Empty", 1, 0),
    ("service_header", "hako_srv_msgs", "ServiceRequestHeader", 268, 0),
    ("service_packet", "hako_srv_msgs", "AckEventRequestPacket", 404, 0),
    ("uint8_array_0", "std_msgs", "UInt8MultiArray", 20, 0),
    ("uint8_array_1", "std_msgs", "UInt8MultiArray", 20, 137),
    ("uint8_array_2", "std_msgs", "UInt8MultiArray", 20, 274),
    ("uint8_array_8", "std_msgs", "UInt8MultiArray", 20, 8),
    ("uint8_array_9", "std_msgs", "UInt8MultiArray", 20, 9),
    ("drones_0", "hako_msgs", "DroneVisualStateArray", 28, 0),
    ("drones_2", "hako_msgs", "DroneVisualStateArray", 28, 76),
)


class PduWireAlignmentTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.root = Path(__file__).resolve().parents[1]
        temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temp.cleanup)
        cls.work_dir = Path(temp.name)
        cls.reference_dir = cls.work_dir / "cpp"
        cls.reference_dir.mkdir()
        cls.manifest = cls.work_dir / "cases.json"
        cls.manifest.write_text(json.dumps([
            {
                "name": name, "package": package, "message": message,
                "snake": convert_snake(message), "module": to_pascal_case(package),
            }
            for name, package, message, _, _ in CASES
        ]), encoding="utf-8")
        tools = ensure_cpp_oracle_tools(cls.root)
        subprocess.run([str(tools["pdu_alignment_dump"]), str(cls.reference_dir)],
                       cwd=cls.root, check=True)

    def run_command(self, command, cwd=None, env=None):
        result = subprocess.run(command, cwd=cwd or self.root, env=env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def output_dir(self, language):
        path = self.work_dir / language
        path.mkdir()
        return path

    def assert_matches_cpp(self, name, binary):
        reference = (self.reference_dir / f"{name}.bin").read_bytes()
        expected_meta = struct.unpack_from("<6I", reference)
        actual_meta = struct.unpack_from("<6I", binary)
        self.assertEqual(actual_meta[3], expected_meta[3], "heap_off")
        self.assertEqual(actual_meta[4], expected_meta[4], "total_size")
        self.assertEqual(len(binary), len(reference), "buffer length")
        self.assertEqual(binary[expected_meta[3]:], reference[expected_meta[3]:], "heap bytes")
        self.assertEqual(binary, reference, "complete PDU")

    def assert_dumps_match_cpp(self, output_dir):
        for name, _, _, _, _ in CASES:
            with self.subTest(case=name):
                self.assert_matches_cpp(name, (output_dir / f"{name}.bin").read_bytes())

    def test_cpp_layout(self):
        for name, package, message, fixed_end, heap_size in CASES:
            with self.subTest(case=name):
                binary = (self.reference_dir / f"{name}.bin").read_bytes()
                fixed_size = int((self.root / "pdu/pdu_size" / package / f"{message}.txt").read_text())
                self.assertEqual(fixed_size, (fixed_end + 7) & ~7)
                heap_off = 24 + fixed_size
                total_size = heap_off + ((heap_size + 7) & ~7)
                self.assertEqual(struct.unpack_from("<6I", binary),
                                 (0x12345678, 1, 24, heap_off, total_size, 0))
                self.assertEqual(len(binary), total_size)
                self.assertEqual(binary[24 + fixed_end:heap_off], bytes(fixed_size - fixed_end))
                self.assertEqual(binary[heap_off + heap_size:], bytes(total_size - heap_off - heap_size))

        # The two nested PWM arrays follow the reserved 64-byte struct array.
        # Their starts at offsets 64 and 68 demonstrate the packed heap layout.
        binary = (self.reference_dir / "drones_2.bin").read_bytes()
        heap_off = 24 + 32
        self.assertEqual(struct.unpack_from("<ii", binary, heap_off + 24), (1, 64))
        self.assertEqual(struct.unpack_from("<ii", binary, heap_off + 32 + 24), (2, 68))

    def test_generated_zero_field_service_packet(self):
        # Reproduce Issue #48's 268-byte header + one-octet empty body using
        # freshly generated converters, without depending on the Dobot messages.
        directory = self.output_dir("generated_service")
        service = directory / "alignment_test/Empty.srv"
        service.parent.mkdir()
        service.write_text("---\n", encoding="utf-8")
        sources = directory / "sources"
        self.run_command([
            sys.executable, "-m", "generators.generate_hako_service_msgs.main", str(service),
            "--out", str(sources),
        ], env={**os.environ, "HAKO_HEADER_PKG": "hako_srv_msgs"})
        message_list = directory / "messages.txt"
        message_list.write_text("alignment_test_msgs/EmptyRequestPacket\n", encoding="utf-8")
        search_paths = directory / "search_paths.txt"
        search_paths.write_text(f"{sources}\n{self.root / 'idl'}\n", encoding="utf-8")
        generated = directory / "generated"
        self.run_command([
            sys.executable, "-m", "generators.generate_hako_pdu_msgs.main", str(message_list),
            "--search-path-file", str(search_paths), "--output-dir", str(generated),
        ])
        offsets = parse_offset_file(generated / "offset/alignment_test_msgs/EmptyRequestPacket.offset")
        self.assertEqual([(entry.offset, entry.size) for entry in offsets], [(0, 268), (268, 1)])
        self.assertEqual((generated / "pdu_size/alignment_test_msgs/EmptyRequestPacket.txt").read_text(), "272")

        cpp = directory / "reference.cpp"
        cpp.write_text(textwrap.dedent('''
            #include <fstream>
            #include "alignment_test_msgs/pdu_cpptype_conv_EmptyRequestPacket.hpp"
            int main() {
                HakoCpp_EmptyRequestPacket source{};
                source.header.request_id = 7;
                source.header.service_name = "RobotMode";
                Hako_EmptyRequestPacket* base = nullptr;
                const int size = hako_convert_cpp2pdu_EmptyRequestPacket(source, &base);
                if (base == nullptr || size <= 0) return 1;
                std::ofstream output("reference.bin", std::ios::binary);
                output.write(static_cast<const char*>(hako_get_top_ptr_pdu(base)), size);
                output.close();
                hako_destroy_pdu(base);
                return output ? 0 : 1;
            }
            '''), encoding="utf-8")
        executable = directory / "reference"
        self.run_command(["c++", "-std=c++17", "-I", str(generated / "types"),
                          "-I", str(self.root / "pdu/types"), str(cpp), "-o", str(executable)])
        self.run_command([str(executable)], cwd=directory)

        for filename in ("binary_io.py", "pdu_utils.py"):
            shutil.copyfile(self.root / "pdu/python" / filename, generated / "python" / filename)
        script = textwrap.dedent('''
            from pathlib import Path
            from generated.python.alignment_test_msgs.pdu_conv_EmptyRequestPacket import (
                EmptyRequestPacket, py_to_pdu_EmptyRequestPacket,
            )
            packet = EmptyRequestPacket()
            packet.header.request_id = 7
            packet.header.service_name = "RobotMode"
            Path("python.bin").write_bytes(py_to_pdu_EmptyRequestPacket(packet))
            ''')
        self.run_command([sys.executable, "-c", script], cwd=directory)
        reference = (directory / "reference.bin").read_bytes()
        self.assertEqual(struct.unpack_from("<6I", reference), (0x12345678, 1, 24, 296, 296, 0))
        self.assertEqual(len(reference), 296)
        self.assertEqual(reference[293:], bytes(3))
        self.assertEqual((directory / "python.bin").read_bytes(), reference)

    def test_python(self):
        for name, package, message, _, _ in CASES:
            with self.subTest(case=name):
                converter = importlib.import_module(f"pdu.python.{package}.pdu_conv_{message}")
                decode = getattr(converter, f"pdu_to_py_{message}")
                encode = getattr(converter, f"py_to_pdu_{message}")
                reference = (self.reference_dir / f"{name}.bin").read_bytes()
                binary = encode(decode(bytearray(reference)))
                self.assertIsInstance(binary, bytearray)
                self.assert_matches_cpp(name, binary)

    def test_javascript(self):
        output_dir = self.output_dir("javascript")
        script = r'''
import fs from 'node:fs';
import path from 'node:path';
const [manifest, referenceDir, outputDir] = process.argv.slice(1);
for (const {name, package: pkg, message} of JSON.parse(fs.readFileSync(manifest, 'utf8'))) {
    const converter = await import(`./pdu/javascript/${pkg}/pdu_conv_${message}.js`);
    const filename = `${name}.bin`;
    const reference = fs.readFileSync(path.join(referenceDir, filename));
    const buffer = reference.buffer.slice(reference.byteOffset, reference.byteOffset + reference.byteLength);
    const object = converter[`pduToJs_${message}`](buffer);
    const binary = converter[`jsToPdu_${message}`](object);
    fs.writeFileSync(path.join(outputDir, filename), new Uint8Array(binary));
}
'''
        self.run_command(["node", "--input-type=module", "-e", script,
                          str(self.manifest), str(self.reference_dir), str(output_dir)])
        self.assert_dumps_match_cpp(output_dir)

    def test_ruby(self):
        if shutil.which("ruby") is None:
            self.skipTest("ruby is not available")
        output_dir = self.output_dir("ruby")
        script = r'''
require 'json'
manifest, reference_dir, output_dir = ARGV
JSON.parse(File.read(manifest)).each do |item|
  require "#{item['package']}/pdu_conv_#{item['message']}"
  converter = HakoPdu.const_get(item['module']).const_get("#{item['message']}Converter")
  filename = "#{item['name']}.bin"
  reference = File.binread(File.join(reference_dir, filename))
  object = converter.public_send("pdu_to_ruby_#{item['snake']}", reference)
  binary = converter.public_send("ruby_to_pdu_#{item['snake']}", object)
  File.binwrite(File.join(output_dir, filename), binary)
end
'''
        self.run_command(["ruby", "-I./pdu/ruby", "-e", script,
                          str(self.manifest), str(self.reference_dir), str(output_dir)])
        self.assert_dumps_match_cpp(output_dir)

    def test_elixir(self):
        if not shutil.which("elixir") or not shutil.which("elixirc"):
            self.skipTest("elixir is not available")
        output_dir = self.output_dir("elixir")
        beam_dir = self.work_dir / "beam"
        beam_dir.mkdir()
        messages = {
            (package, message) for _, package, message, _, _ in CASES
        } | {
            ("std_msgs", "MultiArrayDimension"), ("std_msgs", "MultiArrayLayout"),
            ("hako_srv_msgs", "AckEventRequest"), ("hako_msgs", "DroneVisualState"),
        }
        files = [
            f"pdu/elixir/{package}/pdu_{kind}_{message}.ex"
            for package, message in sorted(messages) for kind in ("type", "conv")
        ]
        self.run_command(["elixirc", "-o", str(beam_dir), *files])
        # Use native Elixir literals so the test also works without a JSON library.
        cases = ",\n".join(
            f'{{"{name}", HakoPdu.{to_pascal_case(package)}.{message}Converter, "{convert_snake(message)}"}}'
            for name, package, message, _, _ in CASES
        )
        script = f'''
[reference_dir, output_dir] = System.argv()
for {{name, converter, function}} <- [{cases}] do
  filename = name <> ".bin"
  reference = File.read!(Path.join(reference_dir, filename))
  object = apply(converter, String.to_atom("pdu_to_elixir_" <> function), [reference])
  binary = apply(converter, String.to_atom("elixir_to_pdu_" <> function), [object])
  File.write!(Path.join(output_dir, filename), binary)
end
'''
        self.run_command(["elixir", "-pa", str(beam_dir), "-e", script,
                          str(self.reference_dir), str(output_dir)])
        self.assert_dumps_match_cpp(output_dir)

    def test_csharp_v2(self):
        output_dir = self.output_dir("csharp_v2")
        project = self.root / "tests/csharp_v2_smoke/CSharpV2Smoke.csproj"
        self.run_command(["dotnet", "run", "--project", str(project), "--", "--alignment-dump",
                          str(self.reference_dir), str(output_dir)])
        self.assert_dumps_match_cpp(output_dir)

    def test_godot_cpp(self):
        output_dir = self.output_dir("godot_cpp")
        script = textwrap.dedent(f'''
            extends SceneTree

            func _init() -> void:
                var extension = load("res://hako_pdu_godot_smoke.gdextension")
                if extension == null:
                    quit(1)
                    return
                var bridge = ClassDB.instantiate("HakoPduGodotSmokeBridge")
                if bridge == null:
                    quit(1)
                    return
                var cases = JSON.parse_string(FileAccess.get_file_as_string({json.dumps(str(self.manifest))}))
                for item in cases:
                    var filename = item["name"] + ".bin"
                    var reference = FileAccess.get_file_as_bytes({json.dumps(str(self.reference_dir))} + "/" + filename)
                    var binary = bridge.reencode_alignment_pdu(item["message"], reference)
                    var output = FileAccess.open({json.dumps(str(output_dir))} + "/" + filename, FileAccess.WRITE)
                    if output == null or binary.is_empty():
                        push_error("Failed to re-encode " + filename)
                        quit(1)
                        return
                    output.store_buffer(binary)
                    output.close()
                quit()
            ''')
        run_godot_cpp_bridge_script(self.root, script)
        self.assert_dumps_match_cpp(output_dir)


if __name__ == "__main__":
    unittest.main()
