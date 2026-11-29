export function setToken(user) {
  localStorage.setItem('token', JSON.stringify(user));
}

export function getToken() {
  const tokenString = localStorage.getItem('token');
  if (tokenString) {
    const userToken = JSON.parse(tokenString);
    return userToken?.token;
  }
  return null;
}

export function getUser() {
  const tokenString = localStorage.getItem('token');
  if (tokenString) {
    return JSON.parse(tokenString);
  }
  return null;
}

export function removeToken() {
  localStorage.removeItem('token');
}
