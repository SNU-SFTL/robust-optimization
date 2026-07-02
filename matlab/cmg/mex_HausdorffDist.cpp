//mex mex_HausdorffDist.cpp -I"D:\Dropbox\paper\projection\boost\boost_1_59_0"
// Code Written by B S SasiKanth, Indian Institute of Technology Guwahati.
// Website: www.bsasikanth.com
// E-Mail:  bsasikanth@gmail.com
// 
// This function computes the Modified Hausdorff Distance (MHD) which is 
// proven to function better than the directed HD as per Dubuisson et al. 
// in the following work:
// 
// M. P. Dubuisson and A. K. Jain. A Modified Hausdorff distance for object 
// matching. In ICPR94, pages A:566-568, Jerusalem, Israel, 1994.
// http://ieeexplore.ieee.org/xpls/abs_all.jsp?arnumber=576361
// 
// The function computed the forward and reverse distances and outputs the 
// minimum of both.
// 
// Format for calling function:
// 
// MHD = ModHausdorffDist(A,B);
// 
// where
// MHD = Modified Hausdorff Distance.
// A -> Point set 1
// B -> Point set 2
// 
// No. of samples of each point set may be different but the dimension of
// the points must be the same.

#include <yvals.h>
#if (_MSC_VER >= 1600)
#define __STDC_UTF_16__
#endif

#include <math.h>
#include <mex.h>


#if !defined(MAX)
#define	MAX(A, B)	((A) > (B) ? (A) : (B))
#endif

#if !defined(MIN)
#define	MIN(A, B)	((A) < (B) ? (A) : (B))
#endif

#if !defined(A)
#define	A(i, j)		A[j*Arows+i]
#endif

#if !defined(B)
#define	B(i, j)		B[j*Brows+i]
#endif

//#include "boost/accumulators/accumulators.hpp"
//#include "boost/accumulators/statistics/stats.hpp"
//#include "boost/accumulators/statistics/weighted_p_square_quantile.hpp"

//using namespace boost::accumulators;

void mexFunction(int nlhs, mxArray *plhs[],	int nrhs, const mxArray *prhs[]) {
    
    // Mapping inputs and outputs
    
    double *hd, *A, *B;
	double A_min, A_max, B_min, B_max, tmp_dist;
    int i, j, k;
    int h_type;
    //typedef accumulator_set<double, stats<tag::weighted_p_square_quantile>, double> accumulator_t;
    //accumulator_t acc(quantile_probability = 0.5);
    
    if (nrhs < 3)
        h_type = 0;
    else
        h_type = (int) mxGetScalar(prhs[2]);
   
    plhs[0] = mxCreateDoubleMatrix(1, 1, mxREAL);
    A = mxGetPr(prhs[0]);
    B = mxGetPr(prhs[1]);
    hd = mxGetPr(plhs[0]);
    
    // Get the sizes of the input arrays
    
    size_t Arows, Acols, Brows, Bcols;
    Arows = mxGetM(prhs[0]);
    Acols = mxGetN(prhs[0]);
    Brows = mxGetM(prhs[1]);
    Bcols = mxGetN(prhs[1]);
    
    // Check for same dimensions
    
    if(Acols != Bcols)
    mexErrMsgTxt("The dimensions of the points in the two feature vectors are different");
    
    if(h_type == 0) {
        A_max = mxGetEps();
        B_max = mxGetEps();
    }
    else if(h_type == 1) {
        A_max = 0.;
        B_max = 0.;
    }
    
    for(i=0;i<Arows;i++) {
		A_min = mxGetInf();
        for(j=0;j<Brows;j++) {
            tmp_dist = 0.;
			for (k=0;k<Acols;k++)
				tmp_dist += pow(A(i,k)-B(j,k),2);
			tmp_dist = sqrt(tmp_dist);
			A_min = MIN(A_min,tmp_dist);
        }
        if(h_type == 0)
            A_max = MAX(A_max,A_min);
        else if(h_type == 1)
            A_max = A_max + A_min; //MAX(A_max,A_min);
                
    }
    if(h_type == 1)
        A_max = A_max / Arows;
    
    for(i=0;i<Brows;i++) {
		B_min = mxGetInf();
        for(j=0;j<Arows;j++) {
            tmp_dist = 0.;
			for (k=0;k<Acols;k++)
				tmp_dist += pow(A(j,k)-B(i,k),2);
			tmp_dist = sqrt(tmp_dist);
			B_min = MIN(B_min,tmp_dist);
        }
        if(h_type == 0)
            B_max = MAX(B_max,B_min);
        else if(h_type == 1)
            B_max = B_max + B_min; //MAX(B_max,B_min);
    }
    if(h_type == 1)
        B_max = B_max / Brows;
    
	*hd = MAX(A_max, B_max);
}
