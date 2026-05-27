#!/bin/bash
#set -e

dir_build="$(pwd)"

# INSTALL PACKAGES
dir_opt="${dir_build}/opt"
mkdir -p "${dir_opt}"
cd "${dir_opt}"

# ------ INSTALL LIME
dir_lime="${dir_opt}/lime-1.3.2"
if [ ! -d "${dir_lime}" ]; then
    wget http://usqcd-software.github.io/downloads/c-lime/lime-1.3.2.tar.gz
    tar xvzf lime-1.3.2.tar.gz
    cd lime-1.3.2/
    ./configure --prefix="${dir_lime}"
    make
    make install
fi

# ----------- LOAD PACKAGES
cd "${dir_build}"
if [ -f env.sh ]; then
  source env.sh
fi

CXX_compiler=g++
MPI_compiler=/share/pkg.7/openmpi/3.1.4/install/bin/mpic++

# ----------- GET GRID
if [ ! -d Grid ]; then
    git clone https://github.com/paboyle/Grid.git
fi
cd Grid

# Bootstrap
time ./bootstrap.sh 2>&1 | tee "${dir_build}/bootstrap.log"
cd "${dir_build}"

# ----------- BUILD GRID (SU2, Nd=4)
mkdir -p build-Nc2-Nd4
cd build-Nc2-Nd4

# Avoid "config.sub: missing argument" from polluted autotools triplet env vars
unset build_alias host_alias target_alias BUILD HOST TARGET || true

../Grid/configure --prefix="${dir_build}/install-grid-Nc2-Nd4" \
                  --with-lime="${dir_lime}" \
                  --with-gmp=/share/pkg.7/gmplib/6.2.1/ \
                  --with-mpfr=/share/pkg/mpfr/4.0.1/ \
                  --enable-simd=AVX2 \
                  --enable-gen-simd-width=256 \
                  --enable-comms=mpi-auto \
                  --enable-tracing=timer \
                  --enable-openmp \
                  --disable-gparity \
                  --disable-fermion-reps \
                  --enable-Nc=2 \
                  CXX=${CXX_compiler} \
                  MPICXX=${MPI_compiler} \
                  CXXFLAGS="-std=c++17 -O3 -fopenmp -I/share/pkg.7/openmpi/3.1.4/install/include/ -I/share/pkg.7/hdf5/1.12.1/install/include/" \
                  LDFLAGS="-L/share/pkg.7/openmpi/3.1.4/install/lib -lmpi -lmpi_cxx -L/share/pkg.7/hdf5/1.12.1/install/lib -lhdf5 -lhdf5_cpp" \
                  2>&1 | tee configure.log

# If your Grid configure supports Nd, add this flag:
#                  --enable-Nd=4 \

time make -j 18 2>&1 | tee make.log
time make install 2>&1 | tee make_install.log

echo
echo "Done. Verify:"
echo "  grep -E \"Nc|Nd\" ${dir_build}/build-Nc2-Nd4/grid.configure.summary || true"
echo "Install prefix:"
echo "  ${dir_build}/install-grid-Nc2-Nd4"
