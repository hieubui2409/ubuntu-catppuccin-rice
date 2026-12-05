import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Open Bar đặt padding lên mọi .button-container, kể cả khi nút bên trong đang
// ẩn (livepatch, update-notifier, tiling-assistant…) — mỗi nút ẩn để lại 4px
// trống làm khoảng cách giữa các island lệch nhau. Gắn class cho container
// rỗng để stylesheet.css bỏ padding đó.
const EMPTY = 'paneltidy-empty';

// Custom Hot Corners vẽ icon 18px không padding nên island chỉ rộng 42px so với
// 52px của các icon khác (16px + 2×6px padding + 2×12px hpadding). CSS theo
// element name không ăn vào nút này, nên đặt inline như AppIndicator làm.
const WIDEN = {CHCEMenuButton: '-natural-hpadding: 17px; -minimum-hpadding: 17px;'};

export default class PanelTidyExtension extends Extension {
    enable() {
        this._watched = new Map();
        this._boxIds = [];
        for (const box of this._boxes()) {
            box.get_children().forEach(c => this._watch(c));
            this._boxIds.push([box, box.connect('child-added', (_b, c) => this._watch(c))]);
        }
    }

    _boxes() {
        return [Main.panel._leftBox, Main.panel._centerBox, Main.panel._rightBox];
    }

    _watch(container) {
        const child = container.get_first_child?.();
        if (!child || this._watched.has(container))
            return;

        const widen = WIDEN[child.constructor.$gtype.name];
        if (widen && !child.style)
            child.set_style(widen);

        const sync = () => {
            if (child.visible)
                container.remove_style_class_name(EMPTY);
            else
                container.add_style_class_name(EMPTY);
        };
        const id = child.connect('notify::visible', sync);
        const destroyId = container.connect('destroy', () => this._watched.delete(container));
        this._watched.set(container, {child, id, destroyId, widen});
        sync();
    }

    disable() {
        this._boxIds.forEach(([box, id]) => box.disconnect(id));
        this._boxIds = null;
        for (const [container, {child, id, destroyId, widen}] of this._watched) {
            child.disconnect(id);
            if (widen && child.style === widen)
                child.set_style(null);
            container.disconnect(destroyId);
            container.remove_style_class_name(EMPTY);
        }
        this._watched = null;
    }
}
