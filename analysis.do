/*********************************************
* 	Do File For Time Series Paper    	     *
* 	EC405: Time Series						 *
* 	Stanley Huang 						     *
*********************************************/


*========================================================*
*         Step 1. Import and set working directory       *
*========================================================*

clear all
cd "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization"
use "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/timeseries_youtube.dta", clear 
destring time_index, replace
destring subs videos views, replace


replace index = . if category == "Nonprofits & Activism"
drop if index == . 
tsset index

*========================================================*
*         Step 2. Build basic descriptive plots.         *
*========================================================*

by category, sort: summarize subs videos views

twoway (line subs time if category == "News & Politics"), title("New subscriber count on YouTube over time") xtitle("Time (weekly)") ytitle("Number of subscribers")
	
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/lineplot.jpeg",  as(jpg) name("Graph") quality(90) replace 

	  
gen lsubs = log(subs)
graph twoway (line lsubs time if category=="News & Politics"), title("Log transformation of subscriber count on YouTube over time") xtitle("Time (weekly)") ytitle("Log of subscribers")

graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/log_lineplot.jpeg",  as(jpg) name("Graph") quality(90) replace 

*==================================================================*
*   Step 3. Perform unit root tests with News & Politics series    *
*==================================================================*


* Dickey-Fuller Tests
dfuller lsubs
dfuller lsubs, drift 
dfuller lsubs, trend

dfuller lsubs, drift lags(2)
dfuller lsubs, trend lags(2)

* Kim-Perron unit root tests with structural breaks done in Matlab 
** Export series so we can use Matlab code 
** Trim the first structural break away
drop if index < 25 
export delimited lsubs using "politics_series.csv", replace
gen lvideos = log(videos)
gen lviews = log(views)
export delimited lvideos using "videos_series.csv", replace
export delimited lviews using "views_series.csv", replace 

* lsubs: difference-stationary
* lvideos: difference-stationary 
* lviews: trend-stationary 


** Reimport the original data to keep trimmed observations 
use "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/timeseries_youtube.dta", clear 
destring time_index, replace
destring subs videos views, replace
replace index = . if category == "Nonprofits & Activism"
drop if index == . 
tsset index
gen lsubs = log(subs)
gen lvideos = log(videos)
gen lviews = log(views)


** Test Dickey-Fuller after first-difference 
dfuller D1.lsubs
dfuller D1.lsubs, drift
dfuller D1.lvideos, drift 
dfuller D1.lviews, drift

** Check if residuals are white noise when we detrend 

graph twoway (line videos time if category=="News & Politics"), name(g1, replace)
graph twoway (line views  time if category=="News & Politics"), name(g2, replace)
graph twoway (line subs   time if category=="News & Politics"), name(g3, replace)

graph combine g1 g2 g3, col(1) title("Levels of Series")
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/levels.jpeg",  as(jpg) name("Graph") quality(90) replace 


graph twoway (line lvideos time if category=="News & Politics") (line lviews time if category=="News & Politics") (line lsubs time if category=="News & Politics"), title("Log levels of videos, subscriber, and views series") xtitle("Time (weekly)") ytitle("Log of series")
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/log_levels.jpeg",  as(jpg) name("Graph") quality(90) replace 

graph twoway (line D1.lvideos time if category=="News & Politics") (line D1.lviews time if category=="News & Politics") (line D1.lsubs time if category=="News & Politics"), title("First difference of videos, subscriber, and views series") xtitle("Time (weekly)") ytitle("Difference in log series")

graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/first_diff_series.jpeg",  as(jpg) name("Graph") quality(90) replace 


** Non-parametric approach to detect candidates best candidates for pulse variables 
	
summarize D1.lsubs if (D1.lsubs < .) & (category == "News & Politics")
local mean = r(mean)
local sd = r(sd)
gen break_flag = abs(D1.lsubs - `mean') > 3* `sd'
replace break_flag = . if category == "Nonprofits & Activism" & missing(D1.lsubs)
count if break_flag == 1
levelsof index if break_flag == 1, local(breaks)

twoway (line D1.lsubs index), ///
    xline(`breaks', lpattern(line) lcolor(red)) ///
    title("Detected Structural Breaks") ///
    ytitle("Log(Subscribers)") xtitle("Time(weeks)")
	
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/fstructural_break_pulse_detect.jpeg", as(jpg) name("Graph") quality(90) replace 

*==========================================================*
*   Step 3. Perform analysis with News & Politics series   *
*==========================================================*

* Autocorrelation function (ACF)
ac D1.lsubs, lags(20) lwidth(medthick) lcolor(blue) ///
    title("ACF of First-Differenced Log(Subscribers)") ///
    ytitle("Autocorrelation") xtitle("Lag") ///
	saving("acf_politics", replace)
  
* Partial autocorrelation function (PACF) 
pac D1.lsubs, lags(20) lwidth(medthick) lcolor(blue) ///
    title("PACF of First-Differenced Log(Subscribers)") ///
    ytitle("Partial Autocorrelation") xtitle("Lag") ///
	saving("pacf_politics", replace)


graph combine acf_politics.gph pacf_politics.gph, ycommon saving("combined_acf_pacf_subs.jpeg", replace)


ac D1.lvideos, lags(20) lwidth(medthick) lcolor(blue) ///
    title("ACF of First-Differenced Log(Videos)") ///
    ytitle("Autocorrelation") xtitle("Lag") ///
	saving("acf_videos", replace)
  
pac D1.lsubs, lags(20) lwidth(medthick) lcolor(blue) ///
    title("PACF of First-Differenced Log(Videos)") ///
    ytitle("Partial Autocorrelation") xtitle("Lag") ///
	saving("pacf_videos", replace)


graph combine acf_videos.gph pacf_videos.gph, ycommon saving("combined_acf_pacf_videos.jpeg", replace)


ac D1.lviews, lags(20) lwidth(medthick) lcolor(blue) ///
    title("ACF of First-Differenced Log(Views)") ///
    ytitle("Autocorrelation") xtitle("Lag") ///
	saving("acf_views", replace)
  
* Partial autocorrelation function (PACF) 
pac D1.lviews, lags(20) lwidth(medthick) lcolor(blue) ///
    title("PACF of First-Differenced Log(Views)") ///
    ytitle("Partial Autocorrelation") xtitle("Lag") ///
	saving("pacf_views", replace)


graph combine acf_views.gph pacf_views.gph, ycommon saving("combined_acf_pacf_views.jpeg", replace)


*==========================================================*
*   Step 4. Build ARIMA models and evaluate IC, residuals  *
*==========================================================*

gen pulse1 = (time_index == 26)
gen pulse2 = (time_index == 54)

arima D1.lsubs pulse1 pulse2, ar(1) nocons
estat aroots
estat ic 
predict r, residuals 
predict y_hat, xb 
gen e2 = r^2
summarize e2, meanonly
display r(sum)
wntestq r
drop r 
drop y_hat 
drop e2
outreg2 using arima_results_ar1.doc, replace ctitle("ARIMA(1) with pulses")

arima D1.lsubs pulse1 pulse2 , ar(1 2)
estat aroots
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/ar_ma_roots.jpg", as(jpg) name("Graph") quality(90) replace 

estat ic 
predict r, residuals
predict xb, xb 
tsline D1.lsubs xb 
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/ar_ma_pred.jpg", as(jpg) name("Graph") quality(90) replace 
gen e2 = r^2
tsline r
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/visualization/ar_ma_resids.jpg", as(jpg) name("Graph") quality(90) replace 
summarize e2, meanonly 
display r(sum)
wntestq r
gen e_sum = abs(r)
summarize e_sum, meanonly 
display r(sum)
drop r
drop e2
outreg2 using arima_results_ar2.doc, replace ctitle("ARIMA(2) with pulses")

arima D1.lsubs pulse1 pulse2, ar(1) ma(1)
estat aroots
estat ic 
predict r, residuals
gen e2 = r^2
summarize e2, meanonly 
display r(sum)
wntestq r
drop r
drop e2
outreg2 using arima_results_ar1ma1.doc, replace ctitle("ARIMA(1,1) with pulses")


quietly arima D1.lsubs pulse1 pulse2, ma(1)
estat aroots 
estat ic 
predict r, residuals
gen e2 = r^2
summarize e2, meanonly 
display r(sum)
wntestq r
drop r
drop e2
outreg2 using arima_results_ma1.doc, replace ctitle("ARIMA(0,1) with pulses")


quietly arima D1.lsubs pulse1 pulse2, ar(1 2) ma(1)
estat aroots
estat ic 
predict r, residuals
predict xb, xb 
gen e2 = r^2
summarize e2, meanonly 
display r(sum)
wntestq r
drop r
drop e2
drop xb 
outreg2 using arima_results_ar2ma1.doc, replace ctitle("ARIMA(2,1) with pulses")


*==========================================================*
*   Step 5. Build VAR   models and evaluate IC, residuals  *
*==========================================================*

tsline lviews lvideos lsubs

** Test for cointegration 

vecrank lsubs lviews lvideos, trend(constant) lag(1) // trace 
vecrank lsubs lviews lvideos, trend(constant) lag(1) max // max 

** Test for cointegration between lsubs and lviews specifically with Engle and Granger's approach

// regress lsubs lviews
// predict e, residuals 
// gen e_squared = e^2
// dfuller e, nocons

** I used egranger because it automates the test using MacKinnon 1989, 2010 values 

** Media theory suggests the following cointegration tests: 
// lvideos (more new videos) -> lviews (more new views)
// lviews (more new views) -> lsubs (more new subs)
// some evidence for lsubs (more new subs) -> lviews more new views 
egranger lsubs lviews 
egranger lviews lsubs
egranger lsubs lvideos
egranger lvideos lviews

** Weirdly, we fail to reject for all of these processes, suggesting there are no cointegrating relationships which contradicts with the Johansen procedure. However, egranger lviews lsubs were nearly signficant at 10% level of significance which could be the source of cointegration from the Johansen procedure. I argue that we can still build a VECM model as such 

varsoc lsubs //(k=1)
varsoc lviews //(k=2)
varsoc lvideos //(k=1)

var D1.lsubs D1.lvideos, lags(1)
vargranger 
varstable
irf create irf, set(var_irf, replace) order(D1.lsubs D1.lvideos) step(20)
irf graph irf oirf 
irf table fevd, noci
graph export "/Users/stanleyhuang/Desktop/01 Projects/Fall 2025/EC405 Time Series/Time Series Paper/true_var/var_irf.jpg", as(jpg) name("Graph") quality(100)

var D1.lsubs D1.lvideos, lags(2) // not significant so we use VAR(1) model 
outreg2 using var2.doc, replace ctitle("VAR(2) Model")
var D1.lsubs D1.lvideos, lags(1)
outreg2 using var1.doc, replace ctitle("VAR(1) Model")
predict var_pred, xb
predict var_resids, resid
gen var_resids_abs = abs(var_resids) // We will compare the absolute value of the VAR and VECM model instead of squared because the errors are extremely small if we take sum of squared errors due to log transformation and first difference. 
summarize var_resids_abs, meanonly 
display r(sum) 

gen var_resids_sq = lsubs_var_resids^2
summarize var_resids_sq, meanonly
display r(sum) 
wntestq var_resids

*==========================================================*
*   Step 5. Build VEC   models and evaluate IC, residuals  *
*==========================================================*

vec lsubs lviews lvideos, rank(1) trend(constant) lag(2) // worst AIC, BIC, HQIC so we proceed with 1 lag 
vec lsubs lviews lvideos, rank(1) trend(constant) lag(1)

outreg2 using vec1.doc, replace ctitle("VECM(1) Model")
predict vecm_pred, xb 
predict vecm_resids, resid
gen vecm_resids_abs = abs(vecm_resids)
summarize vecm_resids_abs, meanonly 
display r(sum)
gen vecm_resids_sq = vecm_resids^2
summarize vecm_resids_sq, meanonly 
display r(sum)
wntestq vecm_resids

tsline vecm_pred

summ vecm_resids_abs, detail 
gsort -vecm_resids_abs
drop in 1/2
gsort index
tsline vecm_resids var_resids
tsline var_resids

tsline vecm_resids var_resids, ///
    legend(order(1 "VECM residuals" 2 "VAR residuals")) ///
    ytitle("Residual") ///
    xtitle("Time") ///
    title("Residual Comparison: VECM vs VAR")
	
graph export "residuals_vecm_vs_var.png", replace
