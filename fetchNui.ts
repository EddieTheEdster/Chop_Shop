interface FetchNuiOptions<T> {
  mockResponse?: T;
  timeout?: number;
}

export async function fetchNui<T = any>(
  eventName: string,
  data?: any,
  options?: FetchNuiOptions<T>
): Promise<T> {
  // Check if we're in development/browser environment
  if (!window.invokeNative) {
    if (options?.mockResponse) {
      return options.mockResponse;
    }
    console.warn(`fetchNui: invokeNative not available for event "${eventName}"`);
    return {} as T;
  }

  return new Promise((resolve, reject) => {
    const timeout = options?.timeout || 10000;
    const timeoutId = setTimeout(() => {
      reject(new Error(`fetchNui: callback timeout for event "${eventName}"`));
    }, timeout);

    try {
      const result = window.invokeNative('invoke', eventName, JSON.stringify(data || {}));
      clearTimeout(timeoutId);
      resolve(JSON.parse(result) as T);
    } catch (error) {
      clearTimeout(timeoutId);
      reject(error);
    }
  });
}
