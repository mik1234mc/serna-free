// 
// Copyright(c) 2009 Syntext, Inc. All Rights Reserved.
// Contact: info@syntext.com, http://www.syntext.com
// 
// This file is part of Syntext Serna XML Editor.
// 
// COMMERCIAL USAGE
// Licensees holding valid Syntext Serna commercial licenses may use this file
// in accordance with the Syntext Serna Commercial License Agreement provided
// with the software, or, alternatively, in accorance with the terms contained
// in a written agreement between you and Syntext, Inc.
// 
// GNU GENERAL PUBLIC LICENSE USAGE
// Alternatively, this file may be used under the terms of the GNU General 
// Public License versions 2.0 or 3.0 as published by the Free Software 
// Foundation and appearing in the file LICENSE.GPL included in the packaging 
// of this file. In addition, as a special exception, Syntext, Inc. gives you
// certain additional rights, which are described in the Syntext, Inc. GPL 
// Exception for Syntext Serna Free Edition, included in the file 
// GPL_EXCEPTION.txt in this package.
// 
// You should have received a copy of appropriate licenses along with this 
// package. If not, see <http://www.syntext.com/legal/>. If you are unsure
// which license is appropriate for your use, please contact the sales 
// department at sales@syntext.com.
// 
// This file is provided AS IS with NO WARRANTY OF ANY KIND, INCLUDING THE
// WARRANTY OF DESIGN, MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE.
/*! Floating point "undefined value" helpers for GCC on Linux
 */
#ifndef MACHDEP_GENERIC_GNUC_MATH_DEFS_H_
#define MACHDEP_GENERIC_GNUC_MATH_DEFS_H_

#include <math.h>
#include <cmath>

// NAN comes from <math.h> (glibc no longer ships <bits/nan.h>)
#ifndef NAN
# include <limits>
# define NAN (std::numeric_limits<float>::quiet_NaN())
#endif

inline bool is_undef(float v)  { return std::isnan(v); }
inline bool is_undef(double v) { return std::isnan(v); }

inline void set_undef(float& v)  { v = NAN; }
inline void set_undef(double& v) { v = NAN; }

inline void set_undef(float* v, unsigned n)  { while(n--) *v++ = NAN; }
inline void set_undef(double* v, unsigned n) { while(n--) *v++ = NAN; }

#endif // MACHDEP_GENERIC_GNUC_MATH_DEFS_H_
