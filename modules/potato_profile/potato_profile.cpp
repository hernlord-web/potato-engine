/**************************************************************************/
/*  potato_profile.cpp */
/**************************************************************************/
/*                         This file is part of:                          */
/*                           POTATO ENGINE                                */
/*               https://github.com/vamjoke/potato-engine                  */
/*                                                                        */
/*               Based on GODOT ENGINE (https://godotengine.org)           */
/*                                                                        */
/*  Copyright (c) 2026 vamjoke (Potato Engine modifications).              */
/*  Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/*  Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/*  Permission is hereby granted, free of charge, to any person obtaining */
/*  a copy of this software and associated documentation files (the       */
/*  "Software"), to deal in the Software without restriction, including   */
/*  without limitation the rights to use, copy, modify, merge, publish,   */
/*  distribute, sublicense, and/or sell copies of the Software, and to    */
/*  permit persons to whom the Software is furnished to do so, subject to */
/*  the following conditions:                                              */
/*                                                                        */
/*  The above copyright notice and this permission notice shall be        */
/*  included in all copies or substantial portions of the Software.       */
/*                                                                        */
/*  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,       */
/*  EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF    */
/*  MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.*/
/*  IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY  */
/*  CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,  */
/*  TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE     */
/*  SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                */
/**************************************************************************/

#include "potato_profile.h"

#include "core/config/project_settings.h"
#include "core/object/class_db.h"
#include "core/os/os.h"
#include "core/version.h"

void PotatoProfile::_bind_methods() {
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_brand"), &PotatoProfile::get_brand);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_author"), &PotatoProfile::get_author);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_upstream"), &PotatoProfile::get_upstream);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_cpu_baseline"), &PotatoProfile::get_cpu_baseline);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_recommended_renderer"), &PotatoProfile::get_recommended_renderer);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_recommended_driver"), &PotatoProfile::get_recommended_driver);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("get_hardware_report"), &PotatoProfile::get_hardware_report);
	ClassDB::bind_static_method("PotatoProfile", D_METHOD("apply_low_spec_preset"), &PotatoProfile::apply_low_spec_preset);
}

String PotatoProfile::get_brand() {
	return "Potato Engine";
}

String PotatoProfile::get_author() {
	return "vamjoke";
}

String PotatoProfile::get_upstream() {
	return "Godot Engine (https://github.com/godotengine/godot)";
}

String PotatoProfile::get_cpu_baseline() {
	return "Intel Core 2 (x86_64, SSE4.1 maximum; no SSE4.2, no POPCNT, no AVX/AVX2)";
}

String PotatoProfile::get_recommended_renderer() {
	return "gl_compatibility";
}

String PotatoProfile::get_recommended_driver() {
	// Potato Engine 1.2.0: on Windows the recommended driver is `opengl3_angle`, which runs the
	// Compatibility renderer through ANGLE's Direct3D 11 backend at Direct3D Feature Level
	// 10_0. That is the only path that works on a GeForce 9400 GT (DirectX 10 / SM 4.0) without
	// requiring a legacy NVIDIA OpenGL 3.3 driver to be installed.
	return "opengl3_angle";
}

Dictionary PotatoProfile::get_hardware_report() {
	Dictionary report;
	report["brand"] = get_brand();
	report["author"] = get_author();
	report["engine_version"] = VERSION_FULL_CONFIG;
	report["cpu_name"] = OS::get_singleton() ? OS::get_singleton()->get_processor_name() : String();
	report["cpu_count"] = OS::get_singleton() ? OS::get_singleton()->get_processor_count() : 0;
	report["memory_info"] = OS::get_singleton() ? OS::get_singleton()->get_memory_info() : Dictionary();
	report["rendering_method"] = OS::get_singleton() ? OS::get_singleton()->get_current_rendering_method() : String();
	report["rendering_driver"] = OS::get_singleton() ? OS::get_singleton()->get_current_rendering_driver_name() : String();
	report["cpu_baseline"] = get_cpu_baseline();
	return report;
}

void PotatoProfile::apply_low_spec_preset() {
	ProjectSettings *ps = ProjectSettings::get_singleton();
	if (!ps) {
		return;
	}

	// Set values in memory without writing project.godot on disk.
	struct SettingValue {
		const char *name;
		int int_value;
		double float_value;
	};
	// Tuned for an Intel Core 2 Duo E8500 (2 cores, no AVX), 6 GB RAM, a mechanical HDD and a
	// GeForce 9400 GT (DirectX 10 / SM 4.0, 512 MB VRAM, no hardware MSAA on the D3D path).
	static const SettingValue values[] = {
		// Anti-aliasing: MSAA is not available at Feature Level 10_0 and is very slow on a 9400 GT.
		{ "rendering/anti_aliasing/quality/msaa_3d", 0, 0.0 },
		{ "rendering/anti_aliasing/quality/msaa_2d", 0, 0.0 },
		// Shadows: tiny atlas, hard filters, no soft shadows.
		{ "rendering/lights_and_shadows/directional_shadow/size", 1024, 0.0 },
		{ "rendering/lights_and_shadows/directional_shadow/size.mobile", 1024, 0.0 },
		{ "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", 0, 0.0 },
		{ "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality.mobile", 0, 0.0 },
		{ "rendering/lights_and_shadows/positional_shadow/atlas_size", 1024, 0.0 },
		{ "rendering/lights_and_shadows/positional_shadow/atlas_size.mobile", 1024, 0.0 },
		{ "rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality", 0, 0.0 },
		{ "rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality.mobile", 0, 0.0 },
		// Textures: the 9400 GT has 512 MB of VRAM, so keep the default texture budget modest and
		// avoid the anisotropic filtering cost, which is not worth it on that card.
		{ "rendering/textures/default_filters/anisotropic_filtering_level", 1, 0.0 },
		{ "rendering/textures/default_filters/texture_mipmap_bias", 0, 0.0 },
		{ "rendering/batching/batch_uses_gpu_buffer", 0, 0.0 },
		// Scaling: every extra full-screen pass costs fill rate on a 9400 GT.
		{ "rendering/scaling_3d/scale", 0, 1.0 },
		{ "rendering/scaling_3d/mode", 0, 0.0 },
		// LOD bias keeps the CPU (2 cores) and the GPU within budget.
		{ "rendering/quality/lod_bias", 0, 1.0 },
		// Physics: fewer solver iterations keep the two CPU cores responsive.
		{ "physics/common/physics_ticks_per_second", 30, 0.0 },
		{ "physics/2d/run_on_separate_thread", 0, 0.0 },
		{ "physics/3d/run_on_separate_thread", 0, 0.0 },
	};
	for (const SettingValue &entry : values) {
		if (!ps->has_setting(entry.name)) {
			continue;
		}
		// Some settings are floats and some are ints/bools; use whichever matches the setting.
		if (ps->get_setting(entry.name).get_type() == Variant::FLOAT) {
			ps->set_setting(entry.name, entry.float_value);
		} else {
			ps->set_setting(entry.name, entry.int_value);
		}
	}

	// The DirectX (ANGLE) path is the one that actually works on DirectX 10 hardware.
	if (ps->has_setting("rendering/gl_compatibility/driver.windows")) {
		ps->set_setting("rendering/gl_compatibility/driver.windows", "opengl3_angle");
	}
	if (ps->has_setting("rendering/renderer/rendering_method")) {
		ps->set_setting("rendering/renderer/rendering_method", "gl_compatibility");
	}
}
