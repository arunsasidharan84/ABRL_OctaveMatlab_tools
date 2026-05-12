function [tfvalues,emd_ampli,emd_phase] = accs_imf2timefreq(imfs,srate,freqs,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_imf2timefreq
%   - To exrtact time frequency values from IMFs obtained from 
%     Empirical Mode Decomposition (EMD)
% 
% Usage: [tfvalues,emd_ampli,emd_phase]  = accs_imf2timefreq(imfs,srate,freqs)
% 
% Inputs:
%       imfs      = Intrinsic Mode Function (IMF) time series 
%                   [nchan x nmodes x nsamples]
%       srate     = sampling rate
%       freqs     = frequencies to evaluate
% 
% Optional Inputs:
%       method    = 'peaktrough' or 'hilbert' (default)
% 
% Outputs:
%       tfvalues  = Complex time-frequency values
%                   [nfreq x nsamples x nchan]
%       emd_ampli = ampltitude time-frequency values
%                   [nfreq x nsamples x nchan]
%       emd_phase = phase time-frequency values
%                   [nfreq x nsamples x nchan]
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Aug 2019; Arun Sasidharan, ABRL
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
% Modified on 24-08-2019 by Arun Sasidharan
%   - added hilbert based approach
% Modified on 18-09-2019 by Arun Sasidharan
%   - Added peak-trough based approach for instantaneous
%   amplitude and phase as default. Hilbert approach fails when the 
%   oscillations are of low magnitude
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin < 3
    help accs_EMDtfplot
    error('Not enough inputs. See help file.');
end
if nargin >= 4 && ~isempty(varargin{1})
    method = varargin{1};
else
    method = 'hilbert';
end

if length(size(imfs)) < 3
    [n_imfs,n_data] = size(imfs);
    n_chan = 1;
else
    [n_chan,n_imfs,n_data] = size(imfs);
end
emd_ampli = nan(length(freqs),n_data,n_chan);
emd_phase = nan(length(freqs),n_data,n_chan);

% Do not analyse frequencies without adequate sample points
freqs(freqs > srate/2.2) = [];

%% Extract frequency specific parameters
for chan_no = 1:n_chan
    for imf_no = 1:n_imfs
        
        if length(size(imfs)) < 3
            signal = imfs(imf_no,:);
        else
            signal = squeeze(imfs(chan_no,imf_no,:));
        end
        signal = reshape(signal,1,n_data);
              
        switch method
            case 'peaktrough' %% Peak and trough based approach
                
                [result,ampli_imf,phase_imf] = accs_peaktrough(signal);  
                
                nwaves = length(result.trough_indx{1})-1;
                % Allocate amplitude and phase values to corresponding frequency of each wave 
                for wave_no = 1:nwaves
                    waveindx = result.trough_indx{1}(wave_no):result.trough_indx{1}(wave_no+1)-1;
                    %phasechangepersample = median(diff(phase_imf(waveindx)));
                    %wavefreq = srate/((2*pi)/phasechangepersample);
                    wavefreq = srate/length(waveindx);
                    [~,freq_indx] = min(abs(wavefreq - freqs));
                    if wavefreq > freqs(end) || wavefreq < freqs(1), continue, end
                    emd_ampli(freq_indx,waveindx,chan_no) = nansum([ampli_imf(waveindx);emd_ampli(freq_indx,waveindx,chan_no)]);
                    emd_phase(freq_indx,waveindx,chan_no) = nanmean([phase_imf(waveindx);emd_phase(freq_indx,waveindx,chan_no)]);
                end
                
            case 'hilbert' %% Hilbert transform based approach
                
                [ampli_imf,phase_imf] = accs_hilbertT(signal);

                % Find the waves
                localmax    = find(diff(sign(diff(phase_imf)))<0) + 1;
                freq_peaks  = srate./diff(localmax);

                % Allocate amplitude and phase values to corresponding frequency of each wave 
                nwaves = length(freq_peaks);
                for wave_no = 1:nwaves
                    [~,freq_indx] = min(abs(freq_peaks(wave_no) - freqs));
                    if freq_peaks(wave_no) > freqs(end) || freq_peaks(wave_no) < freqs(1), continue, end
                    amp_indx = localmax(wave_no):localmax(wave_no+1);
                    emd_ampli(freq_indx,amp_indx,chan_no) = nansum([ampli_imf(amp_indx);emd_ampli(freq_indx,amp_indx,chan_no)]);
                    emd_phase(freq_indx,amp_indx,chan_no) = nanmean([phase_imf(amp_indx);emd_phase(freq_indx,amp_indx,chan_no)]);
                end
        end
    end
end
%% Convert amplitude and phase to a complex time frequency value
tfvalues = emd_ampli.*exp(emd_phase*1i);
