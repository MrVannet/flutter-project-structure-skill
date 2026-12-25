// Merge inside the existing android { buildTypes { release { ... } } } block.
// Preserve real app signing. Enable shrinking only after release validation.
isMinifyEnabled = true
isShrinkResources = true
proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
