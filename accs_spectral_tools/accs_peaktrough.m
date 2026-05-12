function [result,ampli_values,phase_values] = accs_peaktrough(signal)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_peaktrough
%   - To extract peaks and troughs, also compute 
%       instantaneous amplitude and phase values
% 
% Usage: [result,ampli_values,phase_values]  = accs_peaktrough(signal)
% 
% Inputs:
%       signal    = narrow-band filtered time series 
%                   [nchan x nsamples]
% 
% Outputs:
%       result       = structure with peak and trough parameters 
%           result.peak_indx    = indices of peaks      [cell array: nchan x 1]
%           result.trough_indx  = indices of troughs    [cell array: nchan x 1]
%           result.env_lower    = negative side instantaneous ampltitude values [cell array: nchan x 1]
%           result.env_upper    = positive side instantaneous ampltitude values [cell array: nchan x 1]
%       ampli_values = instantaneous ampltitude values (average of lower and upper)
%                      [nsamples x nchan]
%       phase_values = instantaneous phase values
%                      [nsamples x nchan]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Sep 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2019 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

[nchans,npnts]  = size(signal);
time            = 1:npnts;

ampli_values = zeros(nchans,npnts);
phase_values = zeros(nchans,npnts);

% For smoothing use griddedInterpolant if exists (much faster than interp1)
if exist('griddedInterpolant','file')
    dofast = true;
else
    dofast = false;
end

for chan_no = 1:nchans
    %% Identify local min/maxima
    localmin  = [1 find(diff(sign(diff(signal(chan_no,:))))>0)+1 npnts];
    localmax  = [1 find(diff(sign(diff(signal(chan_no,:))))<0)+1 npnts];

    %% Create envelopes by interpolating min/max points
    if dofast % faster method, but works only on recent Matlab versions
        FL = griddedInterpolant(localmin(:),signal(chan_no,localmin)','spline');
        FU = griddedInterpolant(localmax(:),signal(chan_no,localmax)','spline');
        env_lower = FL(time);
        env_upper = FU(time);
    else % backup method, just in case
        env_lower = interp1(localmin,signal(chan_no,localmin),time,'spline');
        env_upper = interp1(localmax,signal(chan_no,localmax),time,'spline');
    end
    
    result.trough_indx{chan_no}  = localmin;
    result.peak_indx{chan_no}    = localmax;    
    result.env_lower{chan_no}    = env_lower;
    result.env_upper{chan_no}    = env_upper;
    
    %% Extract amplitude
    ampli_values(chan_no,:)   = (abs(env_lower)+abs(env_upper))./2;
    
    %% Extract phase
    phase_temp = phase_values(chan_no,:); % Initialize
    
    % If peak starts early, compute phase for incomplete first wave cycle from first peak to trough
    if localmin(2) > localmax(2)
        peakstartearly = true;
        phase_indx2 = localmax(2):localmin(2)-1;
        phase_temp(phase_indx2) = linspace(0,pi,length(phase_indx2));
        missingvalues = fliplr(-phase_temp(phase_indx2));
        if phase_indx2(1) < length(phase_indx2)
            phase_temp(1:phase_indx2(1)) = missingvalues(end-phase_indx2(1)+1:end);
        end
    else
        peakstartearly = false;
    end
    
    % If peak ends later, compute phase for incomplete last wave cycle from last trough to peak
    if localmin(end-1) > localmax(end-1)
        peakendearly = true;
    else
        peakendearly = false;
        phase_indx1 = localmin(end-1):localmax(end-1);
        phase_temp(phase_indx1) = linspace(-pi,0,length(phase_indx1));
        missingvalues = fliplr(-phase_temp(phase_indx1));
        if length(phase_temp) - phase_indx1(end) < length(phase_indx1)
            phase_temp(phase_indx1(end)+1:end) = missingvalues(2:length(phase_temp) - phase_indx1(end) + 1);
        end
    end
    for trough_no = 2:length(localmin)-2 % the first and last cycles are ignored (Each cycle is between two troughs)
        if peakstartearly
            nextpeak = localmax(trough_no+1);
        else
            nextpeak = localmax(trough_no);
        end
        phase_indx1 = localmin(trough_no):nextpeak;            % trough to peak
        phase_indx2 = nextpeak:localmin(trough_no+1)-1;        % peak to next trough
        phase_temp(phase_indx1) = linspace(-pi,0,length(phase_indx1));
        phase_temp(phase_indx2) = linspace(0,pi,length(phase_indx2));
        phaseindx_all = unique([phase_indx1,phase_indx2]);
        
        % If peak starts later, compute phase for incomplete first wave cycle from first trough to peak
        if trough_no == 2 && ~peakstartearly
            phase_temp(1:localmin(2)) = phase_temp(phaseindx_all(1):phaseindx_all(1)+localmin(2)-1);
        end
        
        % If peak ends early, compute phase for incomplete last wave cycle from last trough to peak
        if trough_no == length(localmin)-2 && peakendearly
            phase_temp(localmin(end-1):localmin(end)) = phase_temp(phaseindx_all(end):localmin(end)-1);
        end
        
        %phase_indx = localmin(trough_no):localmin(trough_no+1)-1;
        %phase_temp(phase_indx) = linspace(-pi,pi,length(phase_indx));
    end
    phase_values(chan_no,:)   = phase_temp;
end
