// Stands between a program and Vulkan, for tools/test_kept_shaders.sh: a driver that has something to keep, which the software driver has not. It writes down in the
// file $STAND_IN_LOG how much of it a program brings along, and with how many pipelines and threads it is asked for more. STAND_IN_DRIVER=n: another version of it.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <vulkan/vulkan.h>

#define NEXT(f) ((PFN_##f)dlsym(RTLD_NEXT, #f))
static const char full[5000] = "all that it made of the shaders";
static void note(const char *what, size_t n) { FILE *f = fopen(getenv("STAND_IN_LOG"), "a"); if (f) { fprintf(f, "%s %zu\n", what, n); fclose(f); } }

void vkGetPhysicalDeviceProperties(VkPhysicalDevice d, VkPhysicalDeviceProperties *p) {
    NEXT(vkGetPhysicalDeviceProperties)(d, p);
    const char *e = getenv("STAND_IN_DRIVER"); if (e) p->driverVersion = (uint32_t)atoi(e);
}
VkResult vkCreatePipelineCache(VkDevice d, const VkPipelineCacheCreateInfo *c, const VkAllocationCallbacks *a, VkPipelineCache *out) {
    const bool right = c->initialDataSize == sizeof full && !memcmp(c->pInitialData, full, sizeof full);
    note(right ? "brought" : c->initialDataSize ? "damaged" : "nothing", c->initialDataSize);
    VkPipelineCacheCreateInfo none = *c; none.initialDataSize = 0; none.pInitialData = 0;
    return NEXT(vkCreatePipelineCache)(d, &none, a, out);
}
VkResult vkGetPipelineCacheData(VkDevice d, VkPipelineCache c, size_t *n, void *out) {
    (void)d; (void)c;
    if (out) memcpy(out, full, sizeof full);
    *n = sizeof full;
    return VK_SUCCESS;
}
static void asked(VkPipelineCache c) { note(c ? "kept" : "lost", (size_t)gettid()); }
VkResult vkCreateGraphicsPipelines(VkDevice d, VkPipelineCache c, uint32_t n, const VkGraphicsPipelineCreateInfo *i, const VkAllocationCallbacks *a, VkPipeline *out) { asked(c); return NEXT(vkCreateGraphicsPipelines)(d, c, n, i, a, out); }
VkResult vkCreateComputePipelines(VkDevice d, VkPipelineCache c, uint32_t n, const VkComputePipelineCreateInfo *i, const VkAllocationCallbacks *a, VkPipeline *out) { asked(c); return NEXT(vkCreateComputePipelines)(d, c, n, i, a, out); }
