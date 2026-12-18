/**
 * Copyright (c) 2011-2013 Fabrice THIROUX <fabrice.thiroux@free.fr> (GPL-3+).
 * Copyright (c) 2010-2011 Hong Jen Yee (aka PCMan) <pcman.tw@gmail.com>
 * (GPL-2+).
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 3 of the License, or any
 * later version. See http://www.gnu.org/copyleft/lgpl.html the full text
 * of the license.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.
 */


#include <locale.h>
#include <stdlib.h>
#include <gtk/gtk.h>
#include <glib/gi18n.h>

#include "config.h"
#include "dbus-interface.h"
#include "obsession.h"

/* Forky-Box: look of the dialog. Can also be changed without rebuilding, in
 * ~/.config/gtk-3.0/gtk.css (#obsession-panel selectors there take precedence). */
#ifndef FB_FONT_SIZE
#define FB_FONT_SIZE "12pt"			/* text (theme base font: Ubuntu 10) */
#endif
#ifndef FB_TEXT_COLOR
#define FB_TEXT_COLOR "#f4ea07"		/* text colour (conky yellow) */
#endif
#ifndef FB_HOVER_COLOR
#define FB_HOVER_COLOR "#fff59d"			/* button text under the mouse / with focus (light lemon) */
#endif
#ifndef FB_FOCUS_BG
#define FB_FOCUS_BG "#5c6375"			/* focused button (Enter): background */
#endif
#ifndef FB_FOCUS_BORDER
#define FB_FOCUS_BORDER "#f4ea07"		/* focused button: 1 px border */
#endif
#ifndef FB_FOCUS_GLOW
#define FB_FOCUS_GLOW "alpha(#f4ea07, 0.7)"	/* focused button: glow around it */
#endif
#ifndef FB_ICON_PX
#define FB_ICON_PX 28				/* button icons, in pixels */
#endif

/* Command parameters. */
static char * prompt = NULL;
static char * banner_side = NULL;
static char * banner_path = NULL;

static GOptionEntry opt_entries[] =
{
	{ "prompt", 'p', 0, G_OPTION_ARG_STRING, &prompt, N_("Custom message to show on the dialog"), N_("message") },
	{ "banner", 'b', 0, G_OPTION_ARG_STRING, &banner_path, N_("Banner to show on the dialog"), N_("image file") },
	{ "side", 's', 0, G_OPTION_ARG_STRING, &banner_side, N_("Position of the banner"), "top|left|right|bottom" },
	{ NULL }
};


static void logout_clicked(GtkButton * button, HandlerContext * handler_context);
static void shutdown_clicked(GtkButton * button, HandlerContext * handler_context);
static void reboot_clicked(GtkButton * button, HandlerContext * handler_context);
static void suspend_clicked(GtkButton * button, HandlerContext * handler_context);
static void hibernate_clicked(GtkButton * button, HandlerContext * handler_context);
static void switch_user_clicked(GtkButton * button, HandlerContext * handler_context);
static void cancel_clicked(GtkButton * button, gpointer user_data);
static GtkPositionType get_banner_position(void);
static GdkPixbuf * get_background_pixbuf(void);
#ifdef ENABLE_GTK3
gboolean draw_event(GtkWidget * widget, cairo_t * cr, GdkPixbuf * pixbuf);
#else
gboolean expose_event(GtkWidget * widget, GdkEventExpose * event, GdkPixbuf * pixbuf);
#endif
static gboolean key_press_event(GtkWidget * widget, GdkEventKey * event, gpointer user_data);


/* Forky-Box: button icon of a fixed size. The first name comes from the icon theme
 * (Oxygen, Papirus...), the fallback is an image from the obsession package. */
static GtkWidget * button_image(const char * name, const char * fallback)
{
	const char * names[] = { name, fallback, NULL };
	GIcon * icon = g_themed_icon_new_from_names((char **) names, (fallback != NULL) ? 2 : 1);
	GtkWidget * image = gtk_image_new_from_gicon(icon, GTK_ICON_SIZE_BUTTON);
	gtk_image_set_pixel_size(GTK_IMAGE(image), FB_ICON_PX);
	g_object_unref(icon);
	return image;
}

/* Forky-Box: icon left, always visible (GTK3 hides button images by default). */
static void set_button_image(GtkWidget * button, GtkWidget * image)
{
	gtk_button_set_image(GTK_BUTTON(button), image);
#ifdef ENABLE_GTK3
	gtk_button_set_always_show_image(GTK_BUTTON(button), TRUE);
#endif
	gtk_button_set_alignment(GTK_BUTTON(button), 0.0, 0.5);
}

/* Forky-Box: show an error under the buttons (the label is hidden until then). */
static void show_error(HandlerContext * handler_context, const char * message)
{
	gtk_label_set_text(GTK_LABEL(handler_context->error_label), message);
	gtk_widget_set_visible(handler_context->error_label, message != NULL && *message != '\0');
}

/* Handler for "clicked" signal on Logout button. */
static void logout_clicked(GtkButton * button, HandlerContext * handler_context)
{
	/* kill(handler_context->lxsession_pid, SIGTERM); */
	g_spawn_command_line_async(handler_context->logout_cmd, NULL);
	gtk_main_quit();
}

/* Handler for "clicked" signal on Shutdown button. */
static void shutdown_clicked(GtkButton * button, HandlerContext * handler_context)
{
	GError *err = NULL;
	show_error(handler_context, NULL);

	system_poweroff (handler_context, err);

	if (err)
	{
		show_error(handler_context, err->message);
		g_error_free (err);
	}
	else gtk_main_quit();
}

/* Handler for "clicked" signal on Reboot button. */
static void reboot_clicked(GtkButton * button, HandlerContext * handler_context)
{
	GError *err = NULL;
	show_error(handler_context, NULL);

	system_reboot (handler_context, err);

	if (err)
	{
		show_error(handler_context, err->message);
		g_error_free (err);
	}
	else gtk_main_quit();
}

/* Handler for "clicked" signal on Suspend button. */
static void suspend_clicked(GtkButton * button, HandlerContext * handler_context)
{
	GError *err = NULL;
	show_error(handler_context, NULL);

	system_suspend (handler_context, err);

	if (err)
	{
		show_error(handler_context, err->message);
		g_error_free (err);
	}
	else gtk_main_quit();
}

/* Handler for "clicked" signal on Hibernate button. */
static void hibernate_clicked(GtkButton * button, HandlerContext * handler_context)
{
	GError *err = NULL;
	show_error(handler_context, NULL);

	system_hibernate (handler_context, err);

	if (err)
	{
		show_error(handler_context, err->message);
		g_error_free (err);
	}
	else gtk_main_quit();
}

/* Handler for "clicked" signal on Switch User button. */
static void switch_user_clicked(GtkButton * button, HandlerContext * handler_context)
{
	show_error(handler_context, NULL);
	system_user_switch (handler_context);
	gtk_main_quit();
}

/* Handler for "clicked" signal on Cancel button. */
static void cancel_clicked(GtkButton * button, gpointer user_data)
{
	gtk_main_quit();
}

/* Convert the --side parameter to a GtkPositionType. */
static GtkPositionType get_banner_position(void)
{
	if (banner_side != NULL)
	{
		if (strcmp(banner_side, "right") == 0)
			return GTK_POS_RIGHT;
		if (strcmp(banner_side, "top") == 0)
			return GTK_POS_TOP;
		if (strcmp(banner_side, "bottom") == 0)
			return GTK_POS_BOTTOM;
	}
	return GTK_POS_LEFT;
}

/* Get the background pixbuf. */
static GdkPixbuf * get_background_pixbuf(void)
{
	/* Get the root window pixmap. */
	GdkScreen * screen = gdk_screen_get_default();
#ifdef ENABLE_GTK3
	GdkPixbuf * pixbuf = gdk_pixbuf_get_from_window(
		gdk_get_default_root_window(),
		0,
		0,
		gdk_screen_get_width(screen),		/* Width */
		gdk_screen_get_height(screen));		/* Height */
#else
	GdkPixbuf * pixbuf = gdk_pixbuf_get_from_drawable(
		NULL,					/* Allocate a new pixbuf */
		gdk_get_default_root_window(),		/* The drawable */
		NULL,					/* Its colormap */
		0, 0, 0, 0,				/* Coordinates */
		gdk_screen_get_width(screen),		/* Width */
		gdk_screen_get_height(screen));		/* Height */
#endif

	/* Make the background darker. */
	if (pixbuf != NULL)
	{
		unsigned char * pixels = gdk_pixbuf_get_pixels(pixbuf);
		int width = gdk_pixbuf_get_width(pixbuf);
		int height = gdk_pixbuf_get_height(pixbuf);
		int pixel_stride = ((gdk_pixbuf_get_has_alpha(pixbuf)) ? 4 : 3);
		int row_stride = gdk_pixbuf_get_rowstride(pixbuf);
		int y;
		for (y = 0; y < height; y += 1)
		{
			unsigned char * p = pixels;
			int x;
			for (x = 0; x < width; x += 1)
			{
				p[0] = p[0] / 2;
				p[1] = p[1] / 2;
				p[2] = p[2] / 2;
				p += pixel_stride;
			}
			pixels += row_stride;
		}
	}
	return pixbuf;
}

#ifdef ENABLE_GTK3
/* GTK3: handler for "draw" on background (GTK3 has no "expose_event"). */
gboolean draw_event(GtkWidget * widget, cairo_t * cr, GdkPixbuf * pixbuf)
{
	if (pixbuf != NULL)
	{
		gdk_cairo_set_source_pixbuf(cr, pixbuf, 0, 0);
		cairo_paint(cr);
	}
	return FALSE;
}
#else
/* Handler for "expose_event" on background. */
gboolean expose_event(GtkWidget * widget, GdkEventExpose * event, GdkPixbuf * pixbuf)
{
	if (pixbuf != NULL)
	{
		/* Copy the appropriate rectangle of the root window pixmap to the drawing area.
		 * All drawing areas are immediate children of the toplevel window, so the allocation yields the source coordinates directly. */
#if GTK_CHECK_VERSION(2,14,0)
	   cairo_t * cr = gdk_cairo_create (gtk_widget_get_window(widget));
#else
	   cairo_t * cr = gdk_cairo_create (widget->window);
#endif
	   gdk_cairo_set_source_pixbuf (
		   cr,
		   pixbuf,
		   0,
		   0);

	   cairo_paint (cr);
	   cairo_destroy(cr);
	}
	return FALSE;
}
#endif

/* Esc closes the dialog, same as Cancel. */
static gboolean key_press_event(GtkWidget * widget, GdkEventKey * event, gpointer user_data)
{
	if (event->keyval == GDK_KEY_Escape)
	{
		gtk_main_quit();
		return TRUE;
	}
	return FALSE;
}

/* Main program. */
int main(int argc, char * argv[])
{
#ifdef ENABLE_NLS
	setlocale(LC_ALL, "");
	bindtextdomain(GETTEXT_PACKAGE, PACKAGE_LOCALE_DIR);
	bind_textdomain_codeset(GETTEXT_PACKAGE, "UTF-8");
	textdomain (GETTEXT_PACKAGE);
#endif

	/* Initialize GTK (via g_option_context_parse) and parse command line arguments. */
	GOptionContext * context = g_option_context_new("");
	g_option_context_add_main_entries(context, opt_entries, GETTEXT_PACKAGE);
	g_option_context_add_group(context, gtk_get_option_group(TRUE));
	GError * err = NULL;
	if ( ! g_option_context_parse(context, &argc, &argv, &err))
	{
		g_print(_("Error: %s\n"), err->message);
		g_error_free(err);
		return 1;
	}
	g_option_context_free(context);

	HandlerContext handler_context;
	initialize_context (&handler_context);



	/* Make the button images accessible. */
	gtk_icon_theme_append_search_path(gtk_icon_theme_get_default(), PACKAGE_DATA_DIR "/obsession/images");

	/* Get the background pixbuf. */
	GdkPixbuf * pixbuf = get_background_pixbuf();

	/* Create the toplevel window. */
	GtkWidget * window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
	gtk_window_set_decorated(GTK_WINDOW(window), FALSE);
	gtk_window_fullscreen(GTK_WINDOW(window));
	GdkScreen* screen = gtk_widget_get_screen(window);
	gtk_window_set_default_size(GTK_WINDOW(window), gdk_screen_get_width(screen), gdk_screen_get_height(screen));
	gtk_widget_set_app_paintable(window, TRUE);
#ifdef ENABLE_GTK3
	g_signal_connect(G_OBJECT(window), "draw", G_CALLBACK(draw_event), pixbuf);
#else
	g_signal_connect(G_OBJECT(window), "expose_event", G_CALLBACK(expose_event), pixbuf);
#endif
	g_signal_connect(G_OBJECT(window), "key-press-event", G_CALLBACK(key_press_event), NULL);

	/* Toplevel container */
	GtkWidget* alignment = gtk_alignment_new(0.5, 0.5, 0.0, 0.0);
	gtk_container_add(GTK_CONTAINER(window), alignment);

	GtkWidget* center_area = gtk_event_box_new();
	gtk_container_add(GTK_CONTAINER(alignment), center_area);
#ifdef ENABLE_GTK3
	gtk_widget_set_name(center_area, "obsession-panel");
	GtkCssProvider * css = gtk_css_provider_new();
	gtk_css_provider_load_from_data(css,
		"#obsession-panel { background-color: @theme_bg_color; }\n"
		"#obsession-panel label { font-size: " FB_FONT_SIZE "; color: " FB_TEXT_COLOR "; }\n"
		"#obsession-panel button:hover label, #obsession-panel button:focus label"
		" { color: " FB_HOVER_COLOR "; }\n"
		/* The focused button (what Enter does) must stand out clearly. */
		"#obsession-panel button:focus { background-color: " FB_FOCUS_BG ";"
		" border-color: " FB_FOCUS_BORDER "; box-shadow: 0 0 6px 1px " FB_FOCUS_GLOW "; }\n"
		"#obsession-panel button:focus label { font-weight: bold; }\n"
		"#obsession-panel #obsession-error { color: @error_color; }\n", -1, NULL);
	gtk_style_context_add_provider_for_screen(gtk_widget_get_screen(window),
		GTK_STYLE_PROVIDER(css), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
	g_object_unref(css);
#endif

	GtkWidget* center_vbox = gtk_vbox_new(FALSE, 6);
	gtk_container_set_border_width(GTK_CONTAINER(center_vbox), 12);
	gtk_container_add(GTK_CONTAINER(center_area), center_vbox);

	GtkWidget* controls = gtk_vbox_new(FALSE, 6);

	/* If specified, apply a user-specified banner image. */
	if (banner_path != NULL)
	{
		GtkWidget * banner_image = gtk_image_new_from_file(banner_path);
		GtkPositionType banner_position = get_banner_position();

		switch (banner_position)
		{
			case GTK_POS_LEFT:
			case GTK_POS_RIGHT:
				{
				/* Create a horizontal box to contain the image and the controls. */
				GtkWidget * box = gtk_hbox_new(FALSE, 2);
				gtk_box_pack_start(GTK_BOX(center_vbox), box, FALSE, FALSE, 0);

				/* Pack the image and a separator. */
				gtk_misc_set_alignment(GTK_MISC(banner_image), 0.5, 0.0);
				if (banner_position == GTK_POS_LEFT)
				{
					gtk_box_pack_start(GTK_BOX(box), banner_image, FALSE, FALSE, 2);
					gtk_box_pack_start(GTK_BOX(box), gtk_vseparator_new(), FALSE, FALSE, 2);
					gtk_box_pack_start(GTK_BOX(box), controls, FALSE, FALSE, 2);
				}
				else
				{
					gtk_box_pack_start(GTK_BOX(box), controls, FALSE, FALSE, 2);
					gtk_box_pack_end(GTK_BOX(box), gtk_vseparator_new(), FALSE, FALSE, 2);
					gtk_box_pack_end(GTK_BOX(box), banner_image, FALSE, FALSE, 2);
				}
				}
				break;

			case GTK_POS_TOP:
				gtk_box_pack_start(GTK_BOX(controls), banner_image, FALSE, FALSE, 2);
				gtk_box_pack_start(GTK_BOX(controls), gtk_hseparator_new(), FALSE, FALSE, 2);
				gtk_box_pack_start(GTK_BOX(center_vbox), controls, FALSE, FALSE, 0);
				break;

			case GTK_POS_BOTTOM:
				gtk_box_pack_end(GTK_BOX(controls), banner_image, FALSE, FALSE, 2);
				gtk_box_pack_end(GTK_BOX(controls), gtk_hseparator_new(), FALSE, FALSE, 2);
				gtk_box_pack_start(GTK_BOX(center_vbox), controls, FALSE, FALSE, 0);
				break;
		}
	}
	else
		gtk_box_pack_start(GTK_BOX(center_vbox), controls, FALSE, FALSE, 0);

	/* Create the label. */
	GtkWidget * label = gtk_label_new("");
	if (prompt == NULL)
	{
		const char * session_name = "OpenBox"; // was LXDE
		prompt = g_strdup_printf(_("<b><big>Logout %s session?</big></b>"), session_name);
	}
	gtk_label_set_markup(GTK_LABEL(label), prompt);
	gtk_box_pack_start(GTK_BOX(controls), label, FALSE, FALSE, 4);

	/* Create the Shutdown button. */
	if (handler_context.poweroff)
	{
		GtkWidget * shutdown_button = gtk_button_new_with_mnemonic(_("Sh_utdown"));
		set_button_image(shutdown_button, button_image("system-shutdown", NULL));
		g_signal_connect(G_OBJECT(shutdown_button), "clicked", G_CALLBACK(shutdown_clicked), &handler_context);
		gtk_box_pack_start(GTK_BOX(controls), shutdown_button, FALSE, FALSE, 4);
	}

	/* Create the Reboot button. */
	if (handler_context.reboot)
	{
		GtkWidget * reboot_button = gtk_button_new_with_mnemonic(_("_Reboot"));
		set_button_image(reboot_button, button_image("system-reboot", "system-restart"));
		g_signal_connect(G_OBJECT(reboot_button), "clicked", G_CALLBACK(reboot_clicked), &handler_context);
		gtk_box_pack_start(GTK_BOX(controls), reboot_button, FALSE, FALSE, 4);
	}

	/* Create the Suspend button. */
	if (handler_context.suspend)
	{
		GtkWidget * suspend_button = gtk_button_new_with_mnemonic(_("_Suspend"));
		set_button_image(suspend_button, button_image("system-suspend", NULL));
		g_signal_connect(G_OBJECT(suspend_button), "clicked", G_CALLBACK(suspend_clicked), &handler_context);
		gtk_box_pack_start(GTK_BOX(controls), suspend_button, FALSE, FALSE, 4);
	}

	/* Create the Hibernate button. */
	if (handler_context.hibernate)
	{
		GtkWidget * hibernate_button = gtk_button_new_with_mnemonic(_("_Hibernate"));
		set_button_image(hibernate_button, button_image("system-suspend-hibernate", "system-hibernate"));
		g_signal_connect(G_OBJECT(hibernate_button), "clicked", G_CALLBACK(hibernate_clicked), &handler_context);
		gtk_box_pack_start(GTK_BOX(controls), hibernate_button, FALSE, FALSE, 4);
	}

	/* Create the Switch User button. */
	if (handler_context.switch_user)
	{
		GtkWidget * switch_user_button = gtk_button_new_with_mnemonic(_("S_witch User"));
		set_button_image(switch_user_button, button_image("system-switch-user", NULL));
		g_signal_connect(G_OBJECT(switch_user_button), "clicked", G_CALLBACK(switch_user_clicked), &handler_context);
		gtk_box_pack_start(GTK_BOX(controls), switch_user_button, FALSE, FALSE, 4);
	}

	/* Create the Logout button. */
	GtkWidget * logout_button = gtk_button_new_with_mnemonic(_("_Logout"));
	set_button_image(logout_button, button_image("system-log-out", NULL));
	g_signal_connect(G_OBJECT(logout_button), "clicked", G_CALLBACK(logout_clicked), &handler_context);
	gtk_box_pack_start(GTK_BOX(controls), logout_button, FALSE, FALSE, 4);

	/* Create the Cancel button. */
	GtkWidget * cancel_button = gtk_button_new_with_mnemonic(g_dgettext("gtk30", "_Cancel"));
	set_button_image(cancel_button, button_image("dialog-cancel", "process-stop"));
	g_signal_connect(G_OBJECT(cancel_button), "clicked", G_CALLBACK(cancel_clicked), NULL);
	gtk_box_pack_start(GTK_BOX(controls), cancel_button, FALSE, FALSE, 4);

	/* Create the error text. */
	handler_context.error_label = gtk_label_new("");
	gtk_widget_set_name(handler_context.error_label, "obsession-error");
	gtk_label_set_justify(GTK_LABEL(handler_context.error_label), GTK_JUSTIFY_CENTER);
	gtk_label_set_line_wrap(GTK_LABEL(handler_context.error_label), TRUE);
	gtk_widget_set_no_show_all(handler_context.error_label, TRUE);	/* hidden until an error */
	gtk_box_pack_start(GTK_BOX(controls), handler_context.error_label, FALSE, FALSE, 4);

	/* Show everything. */
	gtk_widget_show_all(window);

	/* Run the main event loop. */
	gtk_main();

	/* Return. */
	return 0;
}
