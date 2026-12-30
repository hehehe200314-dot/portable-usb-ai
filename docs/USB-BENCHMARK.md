# USB read benchmark

After installation, double-click BENCHMARK.bat. The script reads the largest existing file over 100 MB under the project folder (normally the GGUF model). It does not create or modify a benchmark file.

The result is a sequential read estimate. It helps estimate model loading time, but it does not predict tokens per second. CPU, RAM, quantization and model size determine generation speed.

For a rough lower-bound loading estimate:
- 1,100 MB at 5 MB/s: about 220 seconds
- 1,100 MB at 10 MB/s: about 110 seconds
- 1,100 MB at 20 MB/s: about 55 seconds

Actual startup takes longer because the runtime also initializes the model and allocates memory.
