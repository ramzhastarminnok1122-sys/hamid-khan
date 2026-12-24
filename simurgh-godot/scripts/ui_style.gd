extends RefCounted
## ساخت استایل‌های ایرانی دکمه‌ها و پنل‌ها — کاملاً با کد، بدون فایل تم

static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.035, 0.1, 0.88)
	s.border_color = Color(1.0, 0.82, 0.4, 0.45)
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	s.set_content_margin_all(28)
	s.shadow_color = Color(1.0, 0.63, 0.35, 0.18)
	s.shadow_size = 24
	return s


static func hud_box_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.03, 0.09, 0.55)
	s.border_color = Color(1.0, 0.82, 0.4, 0.35)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(6)
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s


static func button_style(primary: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if primary:
		s.bg_color = Color("ffb057")
		s.border_color = Color("ffd166")
	else:
		s.bg_color = Color(0.04, 0.035, 0.1, 0.6)
		s.border_color = Color(1.0, 0.82, 0.4, 0.5)
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(12)
	return s


static func label_glow(col: Color) -> Dictionary:
	# سایه‌ی درخشان نئونی برای متن‌ها
	return {"font_color": col, "shadow_color": Color(col.r, col.g, col.b, 0.5), "shadow_offset_x": 0, "shadow_offset_y": 0, "shadow_outline_size": 6}
