CREATE OR REPLACE FUNCTION public.mask_string(par_inputstring character varying, par_masktext character, par_checkfornumeric numeric DEFAULT 0)
 RETURNS character varying
 LANGUAGE plpgsql
AS $function$
/* -- end of script 3 */
declare
    var_strlength integer default length(par_inputstring);
    var_lenafter integer default length(substr(par_inputstring, strpos(par_inputstring, '@'), length(par_inputstring)));
begin
    if par_inputstring is not null and lower(par_inputstring) <> lower('') and length(par_inputstring) > 2 then
        if lower(par_inputstring) like lower('%_@__%.__%') then
            return overlay(par_inputstring placing repeat(par_masktext,
            case
                when var_strlength - var_lenafter - 1 < 0 then null::int
                else var_strlength - var_lenafter - 1
            end) from 2 for strpos(par_inputstring, '@') - 2);
        else
            if public.is_numeric(par_inputstring) = true and par_checkfornumeric = 1 and length(par_inputstring) > 3 then
                return overlay(par_inputstring placing repeat(par_masktext,
                case
                    when var_strlength - 3 < 0 then null::int
                    else var_strlength - 3
                end) from 2 for var_strlength - 3);
            else
                return overlay(par_inputstring placing repeat(par_masktext,
                case
                    when var_strlength - 2 < 0 then null::int
                    else var_strlength - 2
                end) from 2 for var_strlength - 2);
            end if;
        end if;
    end if;
    return par_inputstring;
end;
$function$
;