# BeeModel in Blood

[BeeModel](https://github.com/bartbeecoders/beemodelrt), a 3D modeller, rebuilt in [Blood](https://blood-lang.org/).
So far: a 3D view that shows and turns the models of a .bee file, and an app of widgets in a window on Linux (Wayland, Vulkan 1.3), with text, menus, number fields and areas that
split and join. The interface library (`BeeUi/ui`, with `BeeUi/text` and `BeeUi/calc`) depends on neither the window nor
any C; `BeeUi/shell` runs an app on it, in a window or from a script.

[Docs/plan.html](Docs/plan.html) is the plan: what is built, what is still to port, and what is new, such as opening Rhino files.

## Build and run

    sudo tools/deps_ubuntu.sh             # Ubuntu 24.04; "test" after it adds what the window test needs
    sudo pacman -S --needed clang lld shaderc wayland libxkbcommon fontconfig vulkan-headers vulkan-icd-loader   # or Arch
    curl -fsSL https://blood-lang.org/install.sh -o install.sh   # read it, then:
    sh install.sh --version 0.0.27
    ./run.sh                              # the other words it takes are at its top

## Blood 0.0.27

`workspace.blood` pins the compiler. Blood is in pre-alpha, promises nothing between versions before 1.0, and marks
most of its releases as breaking, so a newer one is a change of its own: `blood toolchain use X.Y.Z`, then
`blood rewrite --to X.Y.Z` and every test. 0.0.27 was the newest when this began (December 2026).

## Layout

One Blood package per folder, in the places and with the names that beemodelrt has:

    BeeUi/<part>             the interface library; packages are named bee_<part>
    BeeUi/examples/<name>    small programs on it
    BeeModel/<part>          the modeller

`workspace.blood` finds them by itself. In a package: `package.blood`, and `src/` with the tests beside the code in
`*_tests.blood`.

## The 3D view

`BeeModel/scene` has the meshes, places and cameras, `BeeModel/view` gives them to the GPU, and `BeeModel/app` is the window.
The C and the shaders in `BeeModel/view` are beemodelrt's, unchanged. Drag to turn, with Shift to move and with Ctrl to zoom;
the wheel zooms too. It shows meshes with their colours and materials. Not yet: pictures and nodes on them, sketches,
animation, lights and the view that follows rays.

## Modifiers

What an object goes through before it is shown; its own mesh stays as it is. `BeeModel/scene/src/modify.blood` has the table
of them. There are Mirror, Array, Solidify, Subdivision, Bevel, Boolean, Decimate, Remesh and Smooth by angle. Not yet:
Skeleton, Cloth, Soft body, Particles and Liquid; a file that has them says so at the bottom of the view. Choose an object, and
the panel at the side has its modifiers. File, Save keeps what was changed.

Boolean cuts an object with another one, joins the two, or leaves what they share: choose the other one under it, and hide
that with the eye in the list of objects. The edges that it makes stay sharp: it can't round them yet, as beemodelrt can.

`./run.sh modifiers` runs four thousand stacks of them here and in beemodelrt and compares what they make. It needs `rustc`
and a checkout of beemodelrt beside this one.

## Opening and saving

New, Open, Save and Save as are in the File menu, with Ctrl+N, O, S and Shift+S. The page for choosing a file searches as you
type, below the folder too, and takes a path such as `~/Models`; a star keeps a folder among the favourites. A save writes a new file and
then puts it in the place of the old one, which stays beside it with a 1 after its name (`x.bee1`). What this version doesn't show, such as
lights and animation, stays in the file. It asks before changes are lost, and doesn't write over a file that isn't a BeeModel
scene, that the old BeeModel made, or that another program has changed meanwhile. Not yet: autosave, and a copy that brings work back after a crash.

`BeeUi/shell` has all this for any app: `Files` with a `Document`. Disks are read and written on other threads (`src/disk.blood`), so
a slow one doesn't stop the window. `./run.sh saving` tests it.

## .bee files

`BeeModel/files` reads and writes them as beemodelrt does; `src/form.blood` describes the format. beemodelrt proves that no
file makes its reader panic. Blood has no such proof, so tests with cut off and damaged files stand in for it, and
`./run.sh files` compares both versions on thousands of files. It needs `rustc` and a checkout of beemodelrt beside this one.

## Blood and C

Only `BeeUi/window` and `BeeModel/view` have C, which is beemodelrt's, unchanged. `extern service Shim`
declares its functions: a slice `[T]` becomes a pointer and a `size_t`, which is how that C takes its arrays already.
Blood compiles the C itself, from the list in `package.blood`. A package that depends on it says `allow_ffi: true`.
Three things to know:

- `#embed` needs clang 19 or newer, so `run.sh` sets `BLOOD_CC`.
- Blood refuses C flags that it doesn't know, `-fstack-protector-strong` among them; beemodelrt builds with it.
- `tools/gen_window.sh` and `tools/gen_view.sh` make the Wayland protocols and shaders before Blood builds, as Blood runs no other tools.
