function [figid] = accs_plottimefreq(tfvalues,srate,freqs,chanindx,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_plottimefreq
%   - To plot time frequency plot of amplitude/power or phase
% 
% Usage: accs_plottimefreq(tfvalues,srate,freqs,chanindx)
%        [figid]  = accs_plottimefreq(tfvalues,srate,freqs,chanindx,plotype,baseline)
% 
% Inputs:
%       tfvalues  = Complex time-frequency values
%                   [nfreq x nsamples x nchan]
%       srate     = sampling rate
%       freqs     = frequencies to evaluate
%       chanindx  = channel number(s) to plot
% 
% Optional Inputs:
%       plotype   = 	For amplitude: 'voltage' or 'power' 
%                       For phase:     'phase', 'phase-degrees' or 'phase-radians'
%       baseline  = start and end time of baseline for dB conversion (in secs)
% 
% Outputs:
%       figid     = figure handle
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
% Modified on 18-09-2019 by Arun Sasidharan
%   - Added provision for phase in degrees/radians
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin < 4
    help accs_plottimefreq
    error('Not enough inputs. See help file.');
end
if nargin >= 5 && ~isempty(varargin{1})
    plotype = varargin{1};
else
    plotype = 'voltage';
end

n_data  = size(tfvalues,2);
timepts = (1:n_data)/srate;

if nargin >= 6 && ~isempty(varargin{2})
    baseline = varargin{2};
else
    baseline = [timepts(1),timepts(end)];
end

% Check if the time frequency data is from wavelet or EMD
if any(sum(isnan(tfvalues),2)==n_data)
    tfmethod = 'EMD';
else
    tfmethod = 'wavelet';
end

for chan_no = 1:length(chanindx)
    figid = figure(gcf);
    if strcmpi(plotype,'phase') || strcmpi(plotype,'phase-degrees')
        imagedata = angle(tfvalues(:,:,chanindx(chan_no))).*(180/pi);
        h = pcolor(timepts,freqs,imagedata);% This will allow even log spaced frequencies
        set(h, 'EdgeColor', 'none');
        xlim([timepts(1),timepts(end)]);
        val_max = 180;
        caxis([-val_max val_max]);
        color_id = colorbar('location','northoutside');
        set(get(color_id,'ylabel'),'string','degrees');
        xlabel('Time (secs)');
        ylabel('Frequency (Hz)');
        title('Phase')
    elseif strcmpi(plotype,'phase-radians')
        imagedata = angle(tfvalues(:,:,chanindx(chan_no)));
        h = pcolor(timepts,freqs,imagedata);% This will allow even log spaced frequencies
        set(h, 'EdgeColor', 'none');
        xlim([timepts(1),timepts(end)]);
        val_max = pi;
        caxis([-val_max val_max]);
        color_id = colorbar('location','northoutside');
        set(get(color_id,'ylabel'),'string','radians');
        xlabel('Time (secs)');
        ylabel('Frequency (Hz)');
        title('Phase')
    else
        switch tfmethod
            case 'wavelet'
                imagedata = (2*(abs(tfvalues(:,:,chanindx(chan_no)))));% half power goes to negative frequencies
            otherwise
                imagedata = (1*(abs(tfvalues(:,:,chanindx(chan_no)))));
        end
        switch plotype
            case 'power'
                imagedata = imagedata.^2;
                color_unit = 'uV^2';
            case 'dB'
                % compute dB relative to whole epoch
                base_idx = dsearchn(timepts',[baseline(1) baseline(2)]');
                baseMean = mean(imagedata(:,base_idx(1):base_idx(2)),2);
                imagedata = 10*log(bsxfun(@rdivide,imagedata,baseMean));
                color_unit = 'dB';
            otherwise
                color_unit = 'uV';
        end
        h = pcolor(timepts,freqs,imagedata);% This will allow even log spaced frequencies
        set(h, 'EdgeColor', 'none');
        xlim([timepts(1),timepts(end)]);
        val_max = max(quantile(imagedata,0.70,2));
        caxis([-val_max val_max]);
        color_id = colorbar('location','northoutside');
        set(get(color_id,'ylabel'),'string',color_unit);
        xlabel('Time (secs)');
        ylabel('Frequency (Hz)');
        title('Amplitude')
    end
end