if (handle > 0) usb_close(handle);
usb_unwatch();
// buffers an async transfer may still write into are freed only when nothing is running
if (usb_get_pending_count() == 0)
{
    if (buffer_exists(buf)) buffer_delete(buf);
    if (buffer_exists(buf2)) buffer_delete(buf2);
    if (buffer_exists(small)) buffer_delete(small);
}
