// Decode-only VA-API driver: loads the real driver and hides its encode
// entrypoints, so apps that prefer VA-API encode (Phoenix's vulkan-vaapi)
// fall back to another encoder while VA-API decode and VPP keep working.
//
//   LIBVA_DRIVER_NAME=i965dec LIBVA_DRIVERS_PATH=<this>/lib/dri
//   VA_DECODE_ONLY_DRIVER=/path/to/real_drv_video.so  (optional override)
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <va/va.h>
#include <va/va_backend.h>

#ifndef REAL_DRIVER
#define REAL_DRIVER "/run/opengl-driver/lib/dri/i965_drv_video.so"
#endif

#define EXPORT __attribute__((visibility("default")))

static VAStatus (*real_query_entrypoints)(VADriverContextP, VAProfile, VAEntrypoint *, int *);
static VAStatus (*real_create_config)(VADriverContextP, VAProfile, VAEntrypoint, VAConfigAttrib *,
                                      int, VAConfigID *);
static VAStatus (*real_get_config_attributes)(VADriverContextP, VAProfile, VAEntrypoint,
                                              VAConfigAttrib *, int);

static int is_encode(VAEntrypoint e)
{
    switch (e) {
    case VAEntrypointEncSlice:
    case VAEntrypointEncPicture:
    case VAEntrypointEncSliceLP:
    case VAEntrypointFEI:
    case VAEntrypointStats:
        return 1;
    default:
        return 0;
    }
}

static VAStatus query_entrypoints(VADriverContextP ctx, VAProfile profile, VAEntrypoint *list,
                                  int *num)
{
    VAStatus st = real_query_entrypoints(ctx, profile, list, num);
    if (st != VA_STATUS_SUCCESS)
        return st;
    int n = 0;
    for (int i = 0; i < *num; i++)
        if (!is_encode(list[i]))
            list[n++] = list[i];
    *num = n;
    // A profile left with no entrypoint is still listed by vaQueryConfigProfiles;
    // callers then see an empty list, which they treat as unsupported.
    return VA_STATUS_SUCCESS;
}

static VAStatus create_config(VADriverContextP ctx, VAProfile profile, VAEntrypoint entrypoint,
                              VAConfigAttrib *attribs, int num, VAConfigID *id)
{
    if (is_encode(entrypoint))
        return VA_STATUS_ERROR_UNSUPPORTED_ENTRYPOINT;
    return real_create_config(ctx, profile, entrypoint, attribs, num, id);
}

static VAStatus get_config_attributes(VADriverContextP ctx, VAProfile profile,
                                      VAEntrypoint entrypoint, VAConfigAttrib *attribs, int num)
{
    if (is_encode(entrypoint))
        return VA_STATUS_ERROR_UNSUPPORTED_ENTRYPOINT;
    return real_get_config_attributes(ctx, profile, entrypoint, attribs, num);
}

typedef VAStatus (*init_fn)(VADriverContextP);

static VAStatus wrap_init(VADriverContextP ctx)
{
    const char *path = getenv("VA_DECODE_ONLY_DRIVER");
    if (!path || !*path)
        path = REAL_DRIVER;
    void *h = dlopen(path, RTLD_NOW | RTLD_GLOBAL);
    if (!h) {
        fprintf(stderr, "va_decode_only: %s\n", dlerror());
        return VA_STATUS_ERROR_UNKNOWN;
    }

    // The real driver exports one __vaDriverInit_<major>_<minor>; take the newest
    // this libva's major understands.
    init_fn init = NULL;
    char name[64];
    for (int minor = 99; minor >= 0 && !init; minor--) {
        snprintf(name, sizeof name, "__vaDriverInit_%d_%d", VA_MAJOR_VERSION, minor);
        init = (init_fn)dlsym(h, name);
    }
    if (!init) {
        fprintf(stderr, "va_decode_only: no __vaDriverInit_%d_* in %s\n", VA_MAJOR_VERSION, path);
        return VA_STATUS_ERROR_UNKNOWN;
    }

    VAStatus st = init(ctx);
    if (st != VA_STATUS_SUCCESS)
        return st;

    struct VADriverVTable *vt = ctx->vtable;
    real_query_entrypoints = vt->vaQueryConfigEntrypoints;
    real_create_config = vt->vaCreateConfig;
    real_get_config_attributes = vt->vaGetConfigAttributes;
    vt->vaQueryConfigEntrypoints = query_entrypoints;
    vt->vaCreateConfig = create_config;
    vt->vaGetConfigAttributes = get_config_attributes;
    return VA_STATUS_SUCCESS;
}

// libva looks up __vaDriverInit_<VA_MAJOR>_<minor> from its own minor downwards,
// so export a range; every one forwards to the real driver's newest init.
#define INIT(minor)                                                                                \
    EXPORT VAStatus __vaDriverInit_1_##minor(VADriverContextP ctx) { return wrap_init(ctx); }
INIT(0) INIT(1) INIT(2) INIT(3) INIT(4) INIT(5) INIT(6) INIT(7) INIT(8) INIT(9)
INIT(10) INIT(11) INIT(12) INIT(13) INIT(14) INIT(15) INIT(16) INIT(17) INIT(18) INIT(19)
INIT(20) INIT(21) INIT(22) INIT(23) INIT(24) INIT(25) INIT(26) INIT(27) INIT(28) INIT(29)
INIT(30)
