import { defineConfig, transformWithEsbuild } from 'vite';
export default defineConfig({
 base: '/react/',
 define: {'process.env.REACT_APP_API_URL': JSON.stringify(process.env.REACT_APP_API_URL || ''), 'process.env.PUBLIC_URL': JSON.stringify('/react')},
 plugins: [{name: 'jsx-in-js', async transform(code, id) { if (/src\/.*\.js$/.test(id)) return transformWithEsbuild(code, id, {loader: 'jsx', jsx: 'automatic'}); }}],
 optimizeDeps: {esbuildOptions: {loader: {'.js': 'jsx'}}},
 build: {outDir: 'build'}
});
