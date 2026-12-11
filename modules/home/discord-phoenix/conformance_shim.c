/*
 * Vulkan layer: reports a non-zero conformanceVersion for Mesa
 * Intel drivers that leave it at 0.0.0.0 (hasvk on Ivy Bridge), so wgpu
 * stops hiding the adapter. Everything else passes straight through.
 *
 * Enable for one process:
 *   VK_ADD_LAYER_PATH=<dir> VK_INSTANCE_LAYERS=VK_LAYER_TEST_conformance_shim
 */
#include <string.h>
#include <vulkan/vulkan.h>
#include <vulkan/vk_layer.h>

#define EXPORT __attribute__((visibility("default")))

static PFN_vkGetInstanceProcAddr next_gipa;
static PFN_vkGetDeviceProcAddr next_gdpa;
static PFN_vkGetPhysicalDeviceProperties2 next_props2;
static PFN_vkGetPhysicalDeviceProperties2 next_props2_khr;

static void patch(VkPhysicalDeviceProperties2 *props)
{
   for (VkBaseOutStructure *s = props->pNext; s; s = s->pNext) {
      VkConformanceVersion *cv = NULL;
      VkDriverId id = 0;
      if (s->sType == VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_DRIVER_PROPERTIES) {
         VkPhysicalDeviceDriverProperties *d = (void *)s;
         cv = &d->conformanceVersion;
         id = d->driverID;
      } else if (s->sType == VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_PROPERTIES) {
         VkPhysicalDeviceVulkan12Properties *d = (void *)s;
         cv = &d->conformanceVersion;
         id = d->driverID;
      }
      if (cv && id == VK_DRIVER_ID_INTEL_OPEN_SOURCE_MESA && cv->major == 0)
         *cv = (VkConformanceVersion){ 1, 3, 0, 0 };
   }
}

static VKAPI_ATTR void VKAPI_CALL
shim_GetPhysicalDeviceProperties2(VkPhysicalDevice pd, VkPhysicalDeviceProperties2 *p)
{
   next_props2(pd, p);
   patch(p);
}

static VKAPI_ATTR void VKAPI_CALL
shim_GetPhysicalDeviceProperties2KHR(VkPhysicalDevice pd, VkPhysicalDeviceProperties2 *p)
{
   next_props2_khr(pd, p);
   patch(p);
}

static VKAPI_ATTR VkResult VKAPI_CALL
shim_CreateInstance(const VkInstanceCreateInfo *ci, const VkAllocationCallbacks *alloc,
                    VkInstance *instance)
{
   VkLayerInstanceCreateInfo *link = (VkLayerInstanceCreateInfo *)ci->pNext;
   while (link && !(link->sType == VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO &&
                    link->function == VK_LAYER_LINK_INFO))
      link = (VkLayerInstanceCreateInfo *)link->pNext;
   if (!link)
      return VK_ERROR_INITIALIZATION_FAILED;

   next_gipa = link->u.pLayerInfo->pfnNextGetInstanceProcAddr;
   link->u.pLayerInfo = link->u.pLayerInfo->pNext;

   PFN_vkCreateInstance create = (PFN_vkCreateInstance)next_gipa(NULL, "vkCreateInstance");
   VkResult res = create(ci, alloc, instance);
   if (res != VK_SUCCESS)
      return res;

   next_props2 = (PFN_vkGetPhysicalDeviceProperties2)
      next_gipa(*instance, "vkGetPhysicalDeviceProperties2");
   next_props2_khr = (PFN_vkGetPhysicalDeviceProperties2)
      next_gipa(*instance, "vkGetPhysicalDeviceProperties2KHR");
   return VK_SUCCESS;
}

static VKAPI_ATTR VkResult VKAPI_CALL
shim_CreateDevice(VkPhysicalDevice pd, const VkDeviceCreateInfo *ci,
                  const VkAllocationCallbacks *alloc, VkDevice *device)
{
   VkLayerDeviceCreateInfo *link = (VkLayerDeviceCreateInfo *)ci->pNext;
   while (link && !(link->sType == VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO &&
                    link->function == VK_LAYER_LINK_INFO))
      link = (VkLayerDeviceCreateInfo *)link->pNext;
   if (!link)
      return VK_ERROR_INITIALIZATION_FAILED;

   PFN_vkGetInstanceProcAddr gipa = link->u.pLayerInfo->pfnNextGetInstanceProcAddr;
   next_gdpa = link->u.pLayerInfo->pfnNextGetDeviceProcAddr;
   link->u.pLayerInfo = link->u.pLayerInfo->pNext;

   PFN_vkCreateDevice create = (PFN_vkCreateDevice)gipa(NULL, "vkCreateDevice");
   return create(pd, ci, alloc, device);
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL
shim_GetDeviceProcAddr(VkDevice device, const char *name)
{
   if (!strcmp(name, "vkGetDeviceProcAddr"))
      return (PFN_vkVoidFunction)shim_GetDeviceProcAddr;
   return next_gdpa(device, name);
}

EXPORT VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL
shim_GetInstanceProcAddr(VkInstance instance, const char *name)
{
   if (!strcmp(name, "vkGetInstanceProcAddr"))
      return (PFN_vkVoidFunction)shim_GetInstanceProcAddr;
   if (!strcmp(name, "vkCreateInstance"))
      return (PFN_vkVoidFunction)shim_CreateInstance;
   if (!strcmp(name, "vkCreateDevice"))
      return (PFN_vkVoidFunction)shim_CreateDevice;
   if (!strcmp(name, "vkGetDeviceProcAddr"))
      return (PFN_vkVoidFunction)shim_GetDeviceProcAddr;
   if (!strcmp(name, "vkGetPhysicalDeviceProperties2"))
      return (PFN_vkVoidFunction)shim_GetPhysicalDeviceProperties2;
   if (!strcmp(name, "vkGetPhysicalDeviceProperties2KHR"))
      return (PFN_vkVoidFunction)shim_GetPhysicalDeviceProperties2KHR;
   return next_gipa(instance, name);
}
