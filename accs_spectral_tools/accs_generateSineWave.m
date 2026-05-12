function [sine_wave,times] = accs_generateSineWave(freq,duration,amp,srate,phaseoffset)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_generateSineWave
%   - Generate a sine wave
% 
% Usage:    [sine_wave,times] = accs_generateSineWave(freq,time,amp,srate)
% 
% Inputs:
%   freq        = frequency (Hz) of the sine wave
%   duration    = duration (seconds) of the sine wave
%   amp         = half-wave amplitude (uV) of the sine wave
%   srate       = sampling rate (Hz)
%   phaseoffset = phase of sine wave at time zero (degrees)
% 
% Optional Input
%   sine_wave = sine wave time series
%   times     = vector of time points
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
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

% Get the time points
times = 0:1/srate:duration-(1/srate); 

if ~exist('phaseoffset','var') 
    phaseoffset = 0; % start sine wave at zero phase
else
    phaseoffset = 2*pi*(phaseoffset/360);%#ok<NODEF> % convert degrees to radians
end

% Generate the sine wave
sine_wave   = amp*sin(2*pi.*freq.*(times + phaseoffset));
