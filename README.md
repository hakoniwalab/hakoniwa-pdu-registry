[![Ask DeepWiki](https://deepwiki.com/badge.svg)](https://deepwiki.com/hakoniwalab/hakoniwa-pdu-registry)

# hakoniwa-pdu-registry

`hakoniwa-pdu-registry` defines the binary contract of Hakoniwa.
It is the single source of truth for PDU layouts, ensuring that every runtime,
tool, and bridge sees the same structure — reproducibly.

Generated PDUs are treated as long-lived assets rather than disposable outputs.

## Design Philosophy

`hakoniwa-pdu-registry` prioritizes deterministic binary layout stability
over conventional build-time generation workflows.

The source of truth in this project is not only the IDL definitions,
but the fully resolved, compiled, and offset-calculated binary layout
that is committed into the repository.

This design intentionally treats generated artifacts as part of the
binary contract, not as disposable build outputs.

Reproducibility across time, toolchains, and languages is considered
more critical than minimizing repository size or diff noise.

The committed artifacts are considered immutable historical records
of the binary contract at each revision.

## What it is

`hakoniwa-pdu-registry` is the authoritative place to define, generate, and manage Hakoniwa PDUs
(Protocol Data Units) derived from ROS 2 IDL (`.msg`) files.
It stores inputs, templates, and generated outputs so that PDU layouts stay stable across
runtimes and tools.
The registry is the single source of truth for Hakoniwa PDU layouts.

## Why this exists (Motivation)

ROS 2 `.msg` files are easy to author but do not guarantee:

- A canonical, language-agnostic memory layout
- Long-term management of generated outputs
- Reproducible binary compatibility across runtimes and tools

This registry addresses those gaps by versioning the definitions, templates, and generated
artifacts together and by enforcing a reproducible generation pipeline.

## What you get (Outputs / Artifacts)

Generated outputs are committed assets, not disposable byproducts.
Typical outputs include:

- C/C++ headers for PDU layouts and conversions under `pdu/types/`
- Python types and converters under `pdu/python/`
- C++, Python, and JavaScript CDR payload converters for ROS-compatible serialized messages
- JavaScript types and converters under `pdu/javascript/`
- Ruby types and fixed-offset binary converters under `pdu/ruby/`
- Elixir types and fixed-offset binary converters under `pdu/elixir/`
- C# types under `pdu/csharp/`
- Godot GDScript type definitions under `pdu/godot_gd/`
- Godot C++ converters under `pdu/godot_cpp/`
- Godot C++ runtime helpers under `pdu/godot_cpp_runtime/`
- Offset files under `pdu/offset/` and `pdu/offset_text/`
- Aligned size registry under `pdu/pdu_size/`
- CDR minimum payload size registries under `pdu/types/pdu_cdr_size_registry.{h,c}`, `pdu/python/pdu_cdr_size.py`, and `pdu/javascript/pdu_cdr_size.js`
- ROS 2 type hash metadata under `pdu/type_hash/`

## Where to start

- Quickstart (Docker, reproducible): `README.md` below
- Message schema inputs: `idl/`
- Generator entrypoints: `generators/generate_hako_pdu_msgs/main.py`, `generators/generate_hako_service_msgs/main.py`, `generators/generate_hako_action_msgs/main.py`
- Docker scripts: `docker/pull-image.bash`, `docker/run.bash`, `docker/create-image.bash`
- Message list and search paths: `config/ros_msgs.txt`, `config/search_path.txt`
- PDU binary format details: `docs/specs/pdu-binary-format.md`
- Docs index: `docs/README.md`
- External ROS message fetch: `docs/external-message-fetch.md`

## Fetch external ROS message definitions

External ROS repositories can be used as reproducible, temporary inputs without
vendoring their complete source trees. A source manifest pins the repository,
commit, and selected packages:

```bash
python3 tools/fetch.py \
  --sources sources/ackermann_msgs.yaml \
  --output output_msgs \
  --clean
```

The output contains only each selected package's `msg/*.msg` files plus a
deterministic `source-manifest.json` with commit, package license metadata, and
file hashes. `output_msgs/` is local generator input and is ignored by Git. See
[`docs/external-message-fetch.md`](docs/external-message-fetch.md) for the source
schema, safety rules, and dependency boundary.

To fetch and generate only the messages a user requests, run the host-side
Docker wrapper instead of adding them to the large global message list:

```bash
python3 tools/generate_from_sources.py \
  --sources sources/ackermann_msgs.yaml \
  ackermann_msgs/AckermannDrive
```

`config/ros_msgs.txt` and `config/search_path.txt` are not edited. The command
creates temporary files containing only the selected message names and an
additional `output_msgs/` search root, then invokes the pinned Docker generator
in incremental mode. Required transitive dependencies are resolved by the
existing generator; unrelated messages are not regenerated. Use `--cdr` for
CDR-only output or `--output-dir .cache/pdu-smoke` for an isolated trial.

## Quickstart (Docker, reproducible)

This is the recommended way to generate PDUs with a pinned toolchain.

1. Pull (or build) the generator image.

```bash
bash docker/pull-image.bash
# or, if you want to build locally:
# bash docker/create-image.bash
```

The Dockerfile defaults to the ROS distro recorded in `ROS_VERSION.txt`.
The current registry toolchain expects ROS 2 Jazzy:

```bash
cat ROS_VERSION.txt
bash docker/create-image.bash
```

`docker/create-image.bash` also accepts an explicit distro argument, but generated
type hash metadata is guarded to Jazzy and will fail on other distros.

2. For a full registry regeneration, configure the target message list and
search paths.

Edit `config/ros_msgs.txt` to list the ROS messages to convert.
Edit `config/search_path.txt` to point at ROS message definition roots.

3. Start the container.

```bash
bash docker/run.bash
```

`docker/run.bash` also accepts a command for non-interactive host/CI use:

```bash
bash docker/run.bash python3 --version
```

4. Inside the container, run the generator.

```bash
cd /root/workspace/hakoniwa-pdu-registry
python3 -m generators.generate_hako_pdu_msgs.main config/ros_msgs.txt
```

5. Check the generated artifacts.

```text
pdu/types/
pdu/python/
pdu/javascript/
pdu/ruby/
pdu/elixir/
pdu/csharp/
pdu/godot_gd/
pdu/godot_cpp/
pdu/godot_cpp_runtime/
pdu/offset/
pdu/offset_text/
pdu/pdu_size/
pdu/type_hash/
```

### ROS 2 type hash generation

ROS 2 type hash metadata is generated by a separate tool because it depends on
ROS 2 Jazzy `rosidl` type description APIs. The supported distro is managed by
`ROS_VERSION.txt`, and the tool fails if `ROS_DISTRO` is not `jazzy`.

Build and run the Jazzy image:

```bash
bash docker/create-image.bash
bash docker/run.bash
```

Inside the container:

```bash
cd /root/workspace/hakoniwa-pdu-registry
python3 tools/generate_ros2_type_hash.py config/ros_msgs.txt
```

The default output is:

```text
pdu/type_hash/<pkg>/<Msg>.json
```

Each JSON file contains:

- `type_name`
- `hash_algorithm`
- `hash_string`
- `hash_value`
- dependency type hashes
- source `.msg` path

To also write hashes for resolved dependency messages that are not listed
directly in `config/ros_msgs.txt`:

```bash
python3 tools/generate_ros2_type_hash.py config/ros_msgs.txt --all-resolved
```

Messages that cannot be converted by ROS 2 `rosidl_adapter` are skipped with a
warning by default. Use `--strict` to fail instead. This matters for message names
that are accepted by Hakoniwa's generator but do not satisfy ROS 2 interface
naming rules.

### Local run (non-reproducible, reference only)

If you must run outside Docker, ensure you have a compatible ROS 2 installation
and pass `--ros-root` so the generator can resolve standard message packages.
This mode is not guaranteed to be reproducible.

```bash
python3 -m generators.generate_hako_pdu_msgs.main config/ros_msgs.txt \
  --ros-root /path/to/your/ros2/install
```

To regenerate only CDR-related artifacts and skip the slower offset-based PDU
converter generation, pass `--cdr`:

```bash
python3 -m generators.generate_hako_pdu_msgs.main config/ros_msgs.txt --cdr
```

## How it works (high-level)

```
ROS 2 IDL (.msg)
  -> Dependency resolution
  -> Code generation (C/C++/C#/Python/JS/Ruby/Elixir/Godot)
  -> Offset calculation (C compile)
  -> Fixed-offset converter generation (Python/JS/Ruby/Elixir/C# v2/Godot C++)
  -> CDR converter generation (C++/Python/JS)
  -> Size registry generation
  -> Committed PDU artifacts
```

## Repository layout

```
idl/            Input definitions (ROS 2 msg, generated service msg)
template/       Code generation templates
generators/     Python-based generators
pdu/            Generated PDU artifacts
config/         Message lists, search paths
docker/         Reproducible build environment
docs/           Specifications and guidance
```

## PDU format summary

PDUs serialize into:

```
[MetaData][BaseData][HeapData][ExtMeta planned]
```

Key rules (details in `docs/specs/pdu-binary-format.md`):

- `MetaData` is fixed-size and validated by `magicno` and `version`.
- `BaseData` is a C struct with fixed layout and references into `HeapData`.
- `HeapData` stores variable-length payloads referenced by offset/length.
- `epoch` is a generation tag and must only be compared for equality.
- Writers update `epoch` last as the commit marker.
- `ExtMeta` is planned and not implemented in this release.

## Generation workflow

1. Resolve dependencies from `config/ros_msgs.txt` using `config/search_path.txt`.
2. Generate multi-language type definitions into `pdu/`.
3. Calculate BaseData offsets by compiling a small C program.
4. Generate Python, JavaScript, Ruby, Elixir, C# v2, and Godot C++ fixed-offset converters from the offset files.
5. Generate CDR payload converters for C++, Python, and JavaScript.
6. Generate the PDU size registry under `pdu/pdu_size/`.
7. Generate CDR minimum payload size registries for C++, Python, and JavaScript.

## Language support

### Python

Recommended for local use:

```bash
export PYTHONPATH=$PWD
```

Example:

```python
from pdu.python.geometry_msgs.pdu_pytype_Point import Point
from pdu.python.geometry_msgs.pdu_conv_Point import py_to_pdu_Point, pdu_to_py_Point

p = Point()
p.x = 1.23
p.y = 4.56
p.z = 7.89

pdu_bytes = py_to_pdu_Point(p)
restored = pdu_to_py_Point(pdu_bytes)
```

Python also has generated CDR payload converters. These produce ROS-compatible
serialized message payloads with CDR encapsulation, independent of the Hakoniwa
PDU `[MetaData][BaseData][HeapData]` format:

```python
from pdu.python.geometry_msgs.pdu_pytype_Point import Point
from pdu.python.geometry_msgs.pdu_cdr_conv_Point import py_to_cdr_Point, cdr_to_py_Point

p = Point()
p.x = 1.23
p.y = 4.56
p.z = 7.89

cdr_payload = py_to_cdr_Point(p)
restored = cdr_to_py_Point(cdr_payload)
```

The Python CDR backend uses the generated Python message classes directly and
does not require CycloneDDS, pycdr2, Fast-CDR, or a ROS 2 Python runtime.

For CDR size estimates, `pdu/python/pdu_cdr_size.py` provides minimum payload
sizes. These sizes include the 4-byte CDR encapsulation header, count
variable-length sequences as length 0, and count strings as empty strings.

### JavaScript

Generated JS files live under `pdu/javascript/<pkg>/`.
Converters follow the `pdu_conv_<Msg>.js` naming convention.

JavaScript also has generated CDR payload converters:

```javascript
import { Point } from './pdu/javascript/geometry_msgs/pdu_jstype_Point.js';
import { PduPointConverter } from './pdu/javascript/geometry_msgs/pdu_cdr_conv_Point.js';

const p = new Point();
p.x = 1.23;
p.y = 4.56;
p.z = 7.89;

const cdrPayload = PduPointConverter.to_cdr(p);
const restored = PduPointConverter.from_cdr(cdrPayload);
```

The shared JavaScript CDR runtime is generated at
`pdu/javascript/pdu_cdr_runtime.js`.

For CDR size estimates, `pdu/javascript/pdu_cdr_size.js` exports the same
minimum payload size registry for JavaScript.

### Ruby

Generated Ruby files live under `pdu/ruby/<pkg>/`.

Ruby currently has:

- generated type classes named `Pdu::<Pkg>::<Msg>`;
- generated fixed-offset Hakoniwa PDU binary converters named
  `Pdu::<Pkg>::Conv<Msg>`;
- support for fixed fields, fixed arrays, variable arrays, nested structs, and
  nested variable arrays in the Hakoniwa `[MetaData][BaseData][HeapData]`
  binary format.

Example:

```ruby
require_relative "pdu/ruby/geometry_msgs/pdu_type_Point"
require_relative "pdu/ruby/geometry_msgs/pdu_conv_Point"

p = Pdu::GeometryMsgs::Point.new
p.x = 1.23
p.y = 4.56
p.z = 7.89

pdu_bytes = Pdu::GeometryMsgs::ConvPoint.to_pdu(p)
restored = Pdu::GeometryMsgs::ConvPoint.from_pdu(pdu_bytes)
```

Ruby CDR converters are not currently generated. Do not treat Ruby fixed-offset
PDU support as Ruby CDR support.

### Elixir

Generated Elixir files live under `pdu/elixir/<pkg>/`.

Elixir currently has:

- generated structs named `Pdu.<Pkg>.<Msg>`;
- generated fixed-offset Hakoniwa PDU binary converters named
  `Pdu.<Pkg>.Conv<Msg>`;
- support for fixed fields, fixed arrays, variable arrays, nested structs, and
  nested variable arrays in the Hakoniwa `[MetaData][BaseData][HeapData]`
  binary format.

Example:

```elixir
Code.require_file("pdu/elixir/geometry_msgs/pdu_type_Point.ex")
Code.require_file("pdu/elixir/geometry_msgs/pdu_conv_Point.ex")

p = %Pdu.GeometryMsgs.Point{x: 1.23, y: 4.56, z: 7.89}
pdu_bytes = Pdu.GeometryMsgs.ConvPoint.to_pdu(p)
restored = Pdu.GeometryMsgs.ConvPoint.from_pdu(pdu_bytes)
```

Elixir CDR converters are not currently generated. Do not treat Elixir
fixed-offset PDU support as Elixir CDR support.

### Godot

Godot is now a first-class target in this registry.

What is generated:

- `pdu/godot_gd/`: generated `GDScript` types with `from_dict()` / `to_dict()`
- `pdu/godot_cpp/`: generated C++ converters for `PackedByteArray <-> Dictionary`
- `pdu/godot_cpp_runtime/`: shared Godot C++ runtime helpers

What is validated:

- generated `GDScript` smoke
- headless Godot runtime smoke
- GDExtension bridge smoke
- binary interop tests in `tests.test_generated_artifacts`

Current Godot binary interop coverage includes:

- `hako_msgs/GameControllerOperation`
- `hako_msgs/DisturbanceUserCustom`
- `hako_msgs/Disturbance`
- `sensor_msgs/JointState`
- `hako_msgs/SimpleStructVarray`
- `sensor_msgs/PointCloud2`
- `sensor_msgs/LaserScan`
- `sensor_msgs/CameraInfo`
- `std_msgs/MultiArrayLayout`
- `std_msgs/Float64MultiArray`

Godot support currently has two separate version concerns:

- Verified Godot runtime/editor: `4.6.1`
- Native binding source dependency: `godot-cpp` branch `4.5`

This combination is intentional.
At the time this setup was validated, the official `godot-cpp` repository
did not provide a `4.6` branch, so the native binding side uses `4.5`
while runtime validation is performed with Godot `4.6.1`.

In other words:

- `GDScript` runtime tests are verified against Godot `4.6.1`
- `GDExtension` / native bridge work is currently expected to build against `godot-cpp` `4.5`

If this repository later adopts a newer official `godot-cpp` branch,
the native bridge side should be updated explicitly rather than assumed.

### Godot setup

#### 1. Install Godot

Use Godot `4.6.1` if you want the validated setup.

Default test path on macOS:

```bash
/Applications/Godot_mono.app/Contents/MacOS/Godot
```

If your binary is elsewhere, set:

```bash
export HAKO_GODOT_BIN=/path/to/Godot
```

#### 2. Install `scons`

`godot-cpp` uses `scons` to build the native binding library.

```bash
brew install scons
```

#### 3. Clone and build `godot-cpp`

```bash
cd /path/to/your/oss
git clone https://github.com/godotengine/godot-cpp.git
cd godot-cpp
git submodule update --init --recursive
git checkout 4.5
scons platform=macos target=template_debug arch=universal
```

Then point this repository at that checkout:

```bash
export HAKO_GODOT_CPP_ROOT=/path/to/your/oss/godot-cpp
```

Expected inputs from that directory are:

- `include/`
- `gen/include/`
- `gdextension/`
- `bin/libgodot-cpp.macos.template_debug.universal.a`

### Godot test quickstart

Run the Godot-related tests in this order:

```bash
python3 -m unittest tests.test_cdr_generator
python3 -m unittest tests.test_godot_generator
python3 -m unittest tests.test_godot_runtime
python3 -m unittest tests.test_godot_cpp_bridge
python3 -m unittest tests.test_generated_artifacts
```

If you only want the Godot-heavy binary interop checks:

```bash
python3 -m unittest tests.test_generated_artifacts
```

To check 8-byte PDU alignment and byte-for-byte compatibility with the C++
converters across Python, JavaScript, C# v2, Ruby, Elixir, and Godot C++:

```bash
python3 -m unittest tests.test_pdu_wire_alignment
```

If you only want the Ruby/Elixir fixed-offset generation and interop checks:

```bash
python3 -m unittest \
  tests.test_ruby_elixir_generator \
  tests.test_ruby_elixir_generated_artifacts
```

If you only want the CDR interop checks:

```bash
python3 -m unittest \
  tests.test_generated_artifacts.GeneratedArtifactsTest.test_cdr_cpp_oracle_encode_decode_representative_cases \
  tests.test_generated_artifacts.GeneratedArtifactsTest.test_python_cdr_cpp_oracle_interop_representative_cases \
  tests.test_generated_artifacts.GeneratedArtifactsTest.test_python_javascript_cdr_binary_interop_representative_cases
```

This test suite will:

- build C++ oracle dump tools under `tests/cpp/`
- compare generated C++, Python, and JavaScript CDR payloads for representative messages
- syntax-check generated Ruby and compile generated Elixir for representative messages
- compare Ruby and Elixir fixed-offset PDU conversion against C++ and Python oracle data
- build the minimal Godot GDExtension bridge under `tests/godot_cpp_smoke/`
- run headless Godot
- compare Godot conversion results against canonical expectations

Environment variables used by the tests:

```bash
export HAKO_GODOT_BIN=/path/to/Godot
export HAKO_GODOT_CPP_ROOT=/path/to/godot-cpp
```

For detailed test scope, see `test-spec-binary-conversion.md`.

## Service message generator (ROS .srv -> Hakoniwa .msg)

To convert a ROS `.srv` file into Hakoniwa `.msg` files:

```bash
python3 -m generators.generate_hako_service_msgs.main /path/to/YourService.srv \
  --out idl
```

Generated `.msg` files appear under `idl/<srv_pkg>_msgs/msg/`.

## Action message generator (ROS .action -> Hakoniwa .msg)

To convert a ROS `.action` file into Goal, Result, Feedback, and the three
Hakoniwa Action packet `.msg` files:

```bash
python3 -m generators.generate_hako_action_msgs.main \
  idl/action/sample/Fibonacci.action \
  --out idl
```

Generated files appear under `idl/<action_pkg>_action_msgs/msg/`. For the
example above, the package is `idl/sample_action_msgs/msg/`.

Action packet definitions reference the shared headers with an explicit ROS
package qualifier, for example:

```text
hako_action_msgs/ActionRequestHeader header
FibonacciGoal body
```

The body type is unqualified because it is generated in the same
`sample_action_msgs` package as the packet type.

## Relationship to other components

- hakoniwa-core-pro: https://github.com/hakoniwalab/hakoniwa-core-pro
- hakoniwa-pdu-bridge-core: https://github.com/hakoniwalab/hakoniwa-pdu-bridge-core
- hakoniwa-pdu-endpoint: https://github.com/hakoniwalab/hakoniwa-pdu-endpoint
- hakoniwa-pdu-rpc: https://github.com/hakoniwalab/hakoniwa-pdu-rpc

## Status / Roadmap

Current status: Internally used in Hakoniwa core components.

Planned improvements:

- PDU versioning and compatibility checks
- Validation and schema consistency tests
- CI integration for reproducible generation
- Additional language bindings

## Tradeoffs

This project deliberately makes the following tradeoffs:

- Larger repository size in exchange for deterministic layout preservation
- Diff noise in exchange for visible cross-language impact
- Strict Docker workflow in exchange for reproducible generation
- Reduced flexibility in exchange for binary contract stability

These tradeoffs are intentional and align with the requirements
of long-lived distributed robotics systems.

## FAQ

Why not generate on-the-fly?
Generated PDUs are treated as assets to ensure reproducible layouts, stable ABI,
and consistent artifacts across tools and CI.

Is this a ROS replacement?
No. This registry does not replace ROS build or deployment systems.
It only manages PDU definitions and generated artifacts.

How do I add messages?
Edit `config/ros_msgs.txt` and `config/search_path.txt`, then run the generator.

Why commit generated artifacts instead of ignoring them?
Committed outputs preserve binary layout stability, keep ABI compatibility across language
bindings, and enable reproducible CI while preventing toolchain drift.

What guarantees binary compatibility?
Offsets are calculated via compiled C layout, the generated size registry is committed,
and MetaData versioning is enforced.

## TODO

- (none)
