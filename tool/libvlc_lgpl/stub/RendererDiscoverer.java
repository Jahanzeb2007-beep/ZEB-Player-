/*
 * ZEB Player's own stand-in for org.videolan.libvlc.RendererDiscoverer.
 * LGPL-2.1-or-later.
 *
 * VideoLAN's class of this name is GPL, so the LGPL build removes it. flutter_vlc_player still
 * refers to it, so this class offers the same method names and does nothing: it never finds a
 * renderer. ZEB Player has its own casting code and does not use libVLC renderer discovery.
 * Written from the calls flutter_vlc_player makes; contains no VideoLAN code.
 */
package org.videolan.libvlc;

public class RendererDiscoverer {

    public static class Description {
        public final String name;
        public final String longName;

        public Description(String name, String longName) {
            this.name = name;
            this.longName = longName;
        }
    }

    public static class Event {
        public static final int ItemAdded = 0x502;
        public static final int ItemDeleted = 0x503;
        public final int type = 0;

        public RendererItem getItem() {
            return null;
        }
    }

    public interface EventListener {
        void onEvent(Event event);
    }

    public RendererDiscoverer(Object libVlc, String name) {
    }

    public static Description[] list(Object libVlc) {
        return new Description[0];
    }

    public boolean start() {
        return false;
    }

    public void stop() {
    }

    public void setEventListener(EventListener listener) {
    }
}
