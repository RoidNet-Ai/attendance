# -*- coding: utf-8 -*-
"""The Teacher Kit store set, frame by frame.

Every frame is a real capture from test/goldens, placed inside a frame drawn by
canvas2.py. Nothing here draws an app screen: if a capture is missing, the
frame cannot be built, which is the point.

`offset` moves the capture up inside the card, in logical pixels, for the few
frames that open on a block lower down the screen. A tuple is (en, ar) when the
two languages lay out differently.
"""

APP = {
    "name_en": "Teacher Kit: Plan, Seat, Mark",
    "name_ar": "حقيبة المعلم: خطط ومقاعد",
    "palette": dict(primary="#8A3B2E", paper="#FAF6EF", accent="#2F6B63", ink="#20201C"),
    "motif": "notebook",
    # The commit whose test/goldens the current set was drawn from.
    "captures_commit": "237a3c7",
}

# capture, offset, caption en, caption ar
APPLE = [
    ("home",          0, "The register takes minutes, the attendance rate is already worked out",
                          "السجل دقائق، ونسبة الحضور محسوبة سلفاً"),
    ("calc",          0, "The rate, worked out while you mark",
                          "النسبة تُحسب وأنت تسجّل"),
    ("plan",          0, "The week adds up before you commit to it",
                          "الأسبوع يُجمع قبل أن تلتزم به"),
    ("seating",       0, "The pair that must not sit together is flagged first",
                          "الثنائي الممنوع يُنبَّه إليه قبل الطباعة"),
    ("rubric",        0, "A mark that shows the sum behind it",
                          "درجة تُظهر الحساب الذي جاءت منه"),
    ("tools",         0, "Eight calculators, and no spreadsheet",
                          "ثماني حاسبات، بلا جداول"),
    ("add_line",      0, "Present, late, absent, excused, in one pass",
                          "حاضر، متأخر، غائب، بعذر، في تمريرة واحدة"),
    ("export_screen", 0, "What the office asks for, exported in a tap",
                          "ما يطلبه المكتب يُصدَّر بضغطة"),
    ("settings",      0, "Your records leave as a file you own",
                          "سجلاتك تخرج ملفاً تملكه"),
]

PLAY = APPLE[:8]

# The search image: a short claim over the register, sized to read as a thumbnail.
SEARCH = {
    "capture": "home",
    "claim_en": "The plan, the seats and the marks in one app",
    "claim_ar": "الخطة والمقاعد والتقييم في تطبيق واحد",
    "phone_top": 1080,
    "headline_size": 124,
    # Apple's search-ad creative, which is its own size and not the app-store
    # frame's: the search ad ships at 1290x2796 while the app-store set is
    # 1320x2868. Taking the size from the apple profile made this follow the
    # renderer instead of the store, so a re-render after the canvas moved would
    # have quietly changed the search ad to the wrong size.
    "size": (1290, 2796),
}

FEATURE = {
    "capture": "home",
    "promise_en": "The week plan, the seating and the marking, in one place",
    "promise_ar": "خطة الأسبوع والجلوس والتقييم في مكان واحد",
}

# Derived crop offsets, one per frame per store per language.
#
# The card's top and bottom edges must both land in a blank band of that
# language's capture: an offset that ends English cleanly can end Arabic
# inside a row, because the rows are a different height. Each value below
# was computed from the capture's own ink profile, and a frame with no
# blank band to land in is refused rather than nudged to the least-bad row.
OFFSETS = {
    ("apple", "home", "en"): 8,
    ("apple", "rubric", "ar"): 13,
    ("apple", "settings", "en"): 7,
    ("apple", "tools", "ar"): 43,
    ("play", "export_screen", "ar"): 7,
    ("play", "export_screen", "en"): 5,
    ("play", "rubric", "ar"): 11,
    ("play", "seating", "ar"): 7,
    ("play", "seating", "en"): 3,
    ("play", "tools", "ar"): 38,
}

# The unit every offset above is measured in. Two apps, two units, one name:
#
#   capture_row  the frame crops the capture with PIL, so the number is a row of
#                the capture as it was written (2064 rows wide on a tablet), and
#                it is used as measured.
#   logical_px   the card shifts the screen in CSS inside a scaled layout, so the
#                number is a logical pixel of the profile's screen width and is
#                half a capture row at ratio 2.0.
#
# This is not a style question. kneerehab's offsets were written as logical px
# from the ibsdiary habit, and a tablet frame opened 45 rows above its band, so
# the crop sliced the app bar in one language and sat in the gap in the other.
# render.py applies the offset the way this says; checks/shot_units.py in
# roidnet-workflows fails an app whose declaration and mechanism disagree.
OFFSET_UNIT = "logical_px"



# Per-frame bottom crop (row in the capture) and the row the pad reaches. The cut lands in
# the nearest blank band at or below the frame's visible line, whatever the band's colour;
# the pad repeats it, so the clip never lands on a glyph and a tinted section still reads
# as a section.
BOTTOMS = {
    # signature: the register grid runs to the bottom of its capture, so the cut
    # lands in the flat paper band between grid rows, measured per language.
    ('apple', 'signature', 'en'): (2151, 2152),
    ('apple', 'signature', 'ar'): (2099, 2100),
    ('play', 'signature', 'en'): (1623, 1624),
    ('play', 'signature', 'ar'): (1571, 1572),
    ('apple', 'home', 'en'): (2151, 2152),
    ('apple', 'plan', 'en'): (2155, 2156),
    ('apple', 'seating', 'en'): (2155, 2156),
    ('apple', 'rubric', 'en'): (2155, 2156),
    ('apple', 'calc', 'en'): (2155, 2156),
    ('apple', 'tools', 'en'): (2155, 2156),
    ('apple', 'add_line', 'en'): (2155, 2156),
    ('apple', 'export_screen', 'en'): (2155, 2156),
    ('apple', 'settings', 'en'): (2121, 2142),
    ('apple', 'home', 'ar'): (2155, 2156),
    ('apple', 'plan', 'ar'): (2155, 2156),
    ('apple', 'seating', 'ar'): (2155, 2156),
    ('apple', 'rubric', 'ar'): (2156, 2157),
    ('apple', 'calc', 'ar'): (2155, 2156),
    ('apple', 'tools', 'ar'): (2153, 2178),
    ('apple', 'add_line', 'ar'): (2155, 2156),
    ('apple', 'export_screen', 'ar'): (2155, 2156),
    ('apple', 'settings', 'ar'): (2155, 2156),
    ('play', 'home', 'en'): (1630, 1631),
    ('play', 'plan', 'en'): (1630, 1631),
    ('play', 'seating', 'en'): (1619, 1620),
    ('play', 'rubric', 'en'): (1630, 1631),
    ('play', 'calc', 'en'): (1630, 1631),
    ('play', 'tools', 'en'): (1630, 1631),
    ('play', 'add_line', 'en'): (1630, 1631),
    ('play', 'export_screen', 'en'): (1611, 1615),
    ('play', 'home', 'ar'): (1630, 1631),
    ('play', 'plan', 'ar'): (1630, 1631),
    ('play', 'seating', 'ar'): (1612, 1617),
    ('play', 'rubric', 'ar'): (1638, 1639),
    ('play', 'calc', 'ar'): (1630, 1631),
    ('play', 'tools', 'ar'): (1641, 1648),
    ('play', 'add_line', 'ar'): (1630, 1631),
    ('play', 'export_screen', 'ar'): (1608, 1617),
}
