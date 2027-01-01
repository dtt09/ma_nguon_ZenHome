/** Share reads within one generation. A write detaches any older in-flight read. */
export function createDashboardCache<T>(
  load: () => Promise<T>,
  ttlMs: number,
  shouldCache: (data: T) => boolean = () => true,
) {
  let cached: { data: T; cachedAt: number } | undefined;
  let pending: Promise<T> | undefined;

  async function read(force = false) {
    if (!force && cached && Date.now() - cached.cachedAt < ttlMs) {
      return { data: cached.data, cached: true };
    }

    const request = pending ??= load();
    try {
      const data = await request;
      if (pending === request) {
        cached = shouldCache(data) ? { data, cachedAt: Date.now() } : undefined;
      }
      return { data, cached: false };
    } catch (error) {
      if (pending === request) cached = undefined;
      throw error;
    } finally {
      if (pending === request) pending = undefined;
    }
  }

  function invalidate() {
    cached = undefined;
    pending = undefined;
  }

  return { read, invalidate };
}
