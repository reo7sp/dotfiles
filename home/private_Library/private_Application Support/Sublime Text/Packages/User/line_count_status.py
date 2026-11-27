import sublime
import sublime_plugin


def update_line_count(view):
    if view.is_loading() or view.settings().get("is_widget") or not view.sel():
        return

    current_row, current_column = view.rowcol(view.sel()[0].b)
    last_row, _ = view.rowcol(max(0, view.size() - 1))
    # A final newline leaves an extra cursor position but adds no line in Vim.
    current_line = min(current_row, last_row) + 1
    view.set_status(
        "line_count",
        "Line {}/{}, Column {}".format(current_line, last_row + 1, current_column + 1),
    )


def plugin_loaded():
    for window in sublime.windows():
        for view in window.views():
            update_line_count(view)


class LineCountStatus(sublime_plugin.EventListener):
    def on_activated(self, view):
        update_line_count(view)

    def on_load(self, view):
        update_line_count(view)

    def on_modified(self, view):
        update_line_count(view)

    def on_selection_modified(self, view):
        update_line_count(view)
