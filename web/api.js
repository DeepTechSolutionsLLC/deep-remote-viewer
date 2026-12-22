import { localizeError, localizeUnexpectedResponse } from './i18n.js';

export async function api(path, method = 'GET', body) {
  if (method === 'GET' && path === '/api/status' && body === undefined && window.__drvInitialStatus) {
    const initial = window.__drvInitialStatus;
    window.__drvInitialStatus = null;
    return initial;
  }
  let response;
  if (method === 'GET' && path === '/api/status' && body === undefined && window.__drvStatusFetch) {
    const prefetched = window.__drvStatusFetch;
    window.__drvStatusFetch = null;
    response = await prefetched;
  } else {
    response = await fetch(path, {
      method,
      cache: 'no-store',
      headers: body === undefined ? {} : { 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  }
  const text = await response.text();
  let data;
  try {
    data = text ? JSON.parse(text) : {};
  } catch {
    throw new Error(localizeUnexpectedResponse(response.status));
  }
  if (!response.ok) {
    const error = new Error(localizeError(data.error, data.code, response.status));
    error.status = response.status;
    error.code = data.code;
    error.authRequired = Boolean(data.authRequired);
    throw error;
  }
  return data;
}
