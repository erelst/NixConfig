# Daftar lingkungan dev (id → meta). Dipakai dokumentasi; CLI membaca registry.tsv.
{
  rust-env = {
    flakeAttr = "rust-env";
    workDir = "Rust_ENV";
    label = "Rust_ENV (Leptos / Tauri)";
  };
  heroic = {
    flakeAttr = "heroic";
    workDir = "Heroic";
    label = "Heroic (gaming Wayland)";
  };
  all = {
    flakeAttr = "all";
    workDir = "";
    label = "Semua (rust-env + heroic)";
  };
}
