function [imfs,imf_residualvar,imf_freq,imf_env] = accs_EMD(EEGdata,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_EMD
%   - To perform Empirical Mode Decomposition (EMD) on EEG data 
% 
% Usage: [imfs]  = accs_EMD(EEGdata)
%        [imfs,imf_residualvar,imf_freq,imf_env]  = accs_EMD(EEGdata,maxorder,minstd,maxiter,srate,show)
% 
% Inputs:
%       EEGdata  = [nchan x nsamples]
%    
% Optional Inputs:
%       maxorder  = maximum order for EMD (default is 30)
%       minstd    = minimum standard deviation in signal between sifting 
%                   iterations as a stopping critia (default is .5)
%       maxiter   = maximum number of sifting iterations as a stopping critia
%                   (default is 100)
%       srate     = sampling rate (If provided will convert wave interval 
%                   into frequency)
%       show      = True will plot the sifting process 
%                   [Useful for learning or troubleshooting only] 
% 
% Outputs:
%       imfs                = Intrinsic Mode Function (IMF) time series 
%                             [nmodes x nsamples x nchan]
%       imf_residualvar     = explained residual variance by each IMF
%                             [nmodes x nchan]
%       imf_freq            = interval between oscillations (in samples; in Hz if srate provided)
%                             [nmodes x 3 x nchan] (lower, median and upper limits per mode)
%       imf_env             = instantaneous amplitude of each mode
%                             [nmodes x nsamples x nchan]
% 
% DISCLAIMER: code is written based on Mike X Cohen's book titled 
%   "Analyzing Neural Time Series Data"(MIT Press) Chapter 23
%   Mike X Cohen (mikexcohen@gmail.com)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: 2014 Mike X Cohen (mikexcohen@gmail.com)
% Modified author: Jul 2019; Arun Sasidharan, ABRL
% 
% Copyright (C) 2014 Mike X Cohen (mikexcohen@gmail.com)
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
% Modified on 22-07-2019 by Arun Sasidharan
%   - now computes residual variances of each IMF
% Modified on 01-08-2019 by Arun Sasidharan
%   - now outputs frequency and amplitude envelope of each IMF
% Modified on 25-11-2019 by Arun Sasidharan
%   - bug fix for amplitude envelope of each IMF
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin == 0
    help accs_EMD
    error('No inputs. See help file.');
end
if nargin <= 1 || isempty(varargin{1})
	maxorder    = 30;
else
	maxorder    = varargin{1};
end
if nargin <= 2 || isempty(varargin{2})
	minstd      = 0.5;
else
	minstd      = varargin{2};
end
if nargin <= 3 || isempty(varargin{3})
	maxiter     = 100;
else
	maxiter     = varargin{3};
end
if nargin >= 5 && ~isempty(varargin{4})
	srate       = varargin{4};
end
if nargin <= 5 || isempty(varargin{5})
	show        = false;
else
	show        = varargin{5};
end
if nargin > 6    
    help accs_EMD
    error('Too many inputs. See help file.');
end

% Check the input data
if isvector(EEGdata) % one channel data
    EEGdata = reshape(EEGdata,[1 numel(EEGdata)]);
end

[nchans,npnts]  = size(EEGdata);
time            = 1:npnts;

% For smoothing use griddedInterpolant if exists (much faster than interp1)
if exist('griddedInterpolant','file')
    dofast = true;
else
    dofast = false;
end

% Show in seconds & Hz if srate is provided
if exist('srate','var')
    freq_unit = 'Hz';
    time_pts = time/srate;
    time_unit = 'secs';
else
    freq_unit = 'samples';
    time_pts = time;
    time_unit = 'samples';
end

% Initialize vairables
imfs                = zeros(nchans,maxorder+1,npnts);
imf_residualvar     = zeros(nchans,maxorder+1);
imf_freq            = zeros(nchans,maxorder+1,3);
imf_env             = zeros(nchans,maxorder+1,npnts);
imforders           = zeros(1,nchans);

%% loop over channels

for chan_no = 1:nchans
    
    % data from this trial (must be a row vector)
    imfsignal = squeeze(EEGdata(chan_no,:));
    origsignal = imfsignal;
    
    if show, figure; plot(imfsignal); end

    %% loop over IMF order

    imforder = 1;
    stop     = false;

    while ~stop

        %% Iterate over Sifting process

        % Initializations
        standdev = 10;
        numiter  = 0;
        signal   = imfsignal;

        SD = zeros(1,maxiter);
        
        if show, figure; end

        % "Sifting" means iteratively identifying peaks/troughs in the
        % signal, interpolating across peaks/troughs, and then recomputing
        % peaks/troughs in the interpolated signal. Sifting ends when
        % variance between interpolated signal and previous sifting
        % iteration is minimized.
        while standdev>minstd && numiter<maxiter

            % identify local min/maxima
            localmin  = [1 find(diff(sign(diff(signal)))>0)+1 npnts];
            localmax  = [1 find(diff(sign(diff(signal)))<0)+1 npnts];
            
            if exist('srate','var')
                freq_troughs = srate./diff(localmin);
                freq_peaks = srate./diff(localmax);
            else
                freq_troughs = diff(localmin);
                freq_peaks = diff(localmax);
            end
            
            % Create envelopes by interpolating min/max points
            if dofast % faster method, but works only on recent Matlab versions
                FL = griddedInterpolant(localmin(:),signal(localmin)','spline');
                FU = griddedInterpolant(localmax(:),signal(localmax)','spline');
                env_lower = FL(time);
                env_upper = FU(time);
            else % backup method, just in case
                env_lower = interp1(localmin,signal(localmin),time,'spline');
                env_upper = interp1(localmax,signal(localmax),time,'spline');
            end

            % Compute residual and standard deviation
            prevsig   = signal;
            trend     = (env_lower+env_upper)./2;
            signal    = signal - trend;
            standdev  = sum( ((prevsig-signal).^2) ./ (prevsig.^2+eps) ); % eps prevents NaN's

            SD(numiter+1) = standdev;
            
            % Update iterations
            numiter = numiter+1;
            
            % Plot the effect of sifting
            if show
                cla
                hold on;
                plot(time_pts,signal,'k');          
                plot(time_pts,env_lower,'b');
                plot(time_pts,env_upper,'r');
                hold off;
                title(sprintf('IMF %i || Sifting %i || %2.1f-%2.1f%s',...
                    imforder,numiter,...
                    quantile([freq_troughs,freq_peaks],0.25),...
                    quantile([freq_troughs,freq_peaks],0.75),...
                    freq_unit));
                xlabel(time_unit);
                pause(0.01);
            end
            env_lower    = env_lower - trend; %#ok<NASGU>
            env_upper    = env_upper - trend;

        end % end sifting

        SD(SD==0) = [];

        % Compute residual variance
        p               = polyfit(signal,origsignal,1);
        datafit         = p(1) * signal + p(2);
        dataresid       = origsignal - datafit;
        SSresid         = sum(dataresid.^2);
        SStotal         = (length(origsignal)-1) * var(origsignal);
        imf_residualvar(chan_no,imforder)   = 100*(1 - SSresid/SStotal);
        
        % imf is residual of signal and min/max average (already redefined as signal)
        imfs(chan_no,imforder,:) = signal;
        
        % Get imf frequency
        imf_freq(chan_no,imforder,1) = quantile([diff(localmin(2:end-1)),diff(localmax(2:end-1))], 0.75);
        imf_freq(chan_no,imforder,2) = quantile([diff(localmin(2:end-1)),diff(localmax(2:end-1))], 0.50);
        imf_freq(chan_no,imforder,3) = quantile([diff(localmin(2:end-1)),diff(localmax(2:end-1))], 0.25);
        
        % Get imf instantaneous amplitude
        imf_env(chan_no,imforder,:) = env_upper;
        
        imforder = imforder+1;

        %% residual is new signal
        imfsignal = imfsignal-signal;

        %% stop when few points are left

        if numel(localmax)<5 || imforder>maxorder
            stop=true;
        end

    end % end Sifting

    imfs(chan_no,imforder,:) = imfsignal;% Residual signal becomes the last IMF
    imforders(chan_no) = imforder;
    % Compute residual variance of residual signal
    p               = polyfit(imfsignal,origsignal,1);
    datafit         = p(1) * imfsignal + p(2);
    dataresid       = origsignal - datafit;
    SSresid         = sum(dataresid.^2);
    SStotal         = (length(origsignal)-1) * var(origsignal);
    imf_residualvar(chan_no,imforder)   = 100*(1 - SSresid/SStotal);
        
end % end channels

%% clean up

if exist('srate','var')
    imf_freq = srate ./ (imf_freq);
end

%% Merge the latter imfs to form uniform size
nimfs = min(maxorder,min(imforders));

imfs(:,nimfs+1,:) = sum(imfs(:,nimfs+1:end,:),2);
    imfs(:,nimfs+2:end,:) = [];
imf_residualvar(:,nimfs+1) = sum(imf_residualvar(:,nimfs+1:end),2);
    imf_residualvar(:,nimfs+2:end) = [];
imf_freq(:,nimfs+1,:) = sum(imf_freq(:,nimfs+1:end,:),2);
    imf_freq(:,nimfs+2:end,:) = [];
imf_env(:,nimfs+1,:) = sum(imf_env(:,nimfs+1:end,:),2);
    imf_env(:,nimfs+2:end,:) = [];


%imfs = squeeze(imfs); % in case no trials and/or channels

%% Reshape the variables
imfs            = permute(imfs,[2,3,1]);
imf_residualvar = permute(imf_residualvar,[2,1]);
imf_freq        = permute(imf_freq,[2,3,1]);
imf_env         = permute(imf_env,[2,3,1]);