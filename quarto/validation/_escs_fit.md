The **fit** of a factor model with $d$ degrees of freedom comes from its $\chi^2$, the $\chi_0^2$ of a model without any factor ($d_0$ degrees of freedom) and the number of people $n$:

$$CFI = 1 - \frac{\max(\chi^2 - d,\ 0)}{\max(\chi_0^2 - d_0,\ 0)}$$

$$TLI = \frac{\chi_0^2 / d_0 - \chi^2 / d}{\chi_0^2 / d_0 - 1}$$

$$RMSEA = \sqrt{\frac{\max(\chi^2 - d,\ 0)}{d\,n}}$$

$$BIC = \chi^2 - d \log n + c$$

SRMR is the size of a typical difference between a correlation in the data and the same correlation in the model. CFI and TLI should be high, RMSEA and SRMR low. Common rules for a good fit are .95 or more for CFI and TLI, .06 or less for RMSEA and .08 or less for SRMR (Hu & Bentler, 1999). The BIC compares models of the same answers, and $c$ is the same for all of them. The model with the lower BIC is the better compromise between fit and number of parameters.
