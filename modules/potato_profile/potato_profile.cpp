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
	return "opengl3";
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
		int value;
	};
	static const SettingValue values[] = {
		{ "rendering/anti_aliasing/quality/msaa_3d", 0 },
		{ "rendering/anti_aliasing/quality/msaa_2d", 0 },
		{ "rendering/lights_and_shadows/directional_shadow/size", 1024 },
		{ "rendering/lights_and_shadows/directional_shadow/size.mobile", 1024 },
		{ "rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", 0 },
		{ "rendering/lights_and_shadows/positional_shadow/atlas_size", 1024 },
		{ "rendering/lights_and_shadows/positional_shadow/atlas_size.mobile", 1024 },
		{ "rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality", 0 },
		{ "rendering/textures/default_filters/anisotropic_filtering_level", 1 },
	};
	for (const SettingValue &entry : values) {
		if (ps->has_setting(entry.name)) {
			ps->set_setting(entry.name, entry.value);
		}
	}
}
