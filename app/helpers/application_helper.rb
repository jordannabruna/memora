module ApplicationHelper
  # How wide each kind of screen grows on a wider display. Every width starts at the phone's
  # 430px, so a phone (and anything below md) sees the screen exactly as the prototype drew it;
  # from md up, a form keeps a form's measure, a memory's detail a reading width with room for
  # its photos, and the timeline spreads its cards over the screen. Written out in full so
  # Tailwind finds the classes.
  SCREEN_WIDTHS = {
    form: "max-w-[430px] md:max-w-xl",
    detail: "max-w-[430px] md:max-w-3xl lg:max-w-4xl",
    wide: "max-w-[430px] md:max-w-3xl lg:max-w-5xl xl:max-w-7xl"
  }.freeze

  # The max-width classes of the column a screen sits in: the one the view asked for with
  # content_for(:screen_width), or a form's when it didn't. The layout's <main> uses it, and so
  # does anything fixed to the viewport (the "+" button, the editors' bottom sheets), which would
  # otherwise lose the column's edges.
  def screen_width_classes(width = content_for(:screen_width))
    SCREEN_WIDTHS.fetch(width.presence&.to_sym || :form)
  end
end
